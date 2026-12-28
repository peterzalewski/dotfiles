#!/usr/bin/env python3
"""A throwaway project for the coordinator skill's tests.

    sandbox.py CASE DIR [SKILL]    build DIR/repo (with a bare origin) and DIR/env.sh

Give the test agent rules.md, with DIR and an outputs folder filled in, and a
copy of the skill without this evals folder, which holds the grading. SKILL is
the version whose brief the worker case gets; default, the one this file is in.

`source DIR/env.sh` puts stand-ins for gh and rex first on PATH. They keep their
state in DIR/state.json and log every call to DIR/calls.log, so a test agent can
file issues, open tabs and merge without touching anything real. The stand-ins
are this file, run under those names.
"""
import json, os, re, subprocess, sys
from pathlib import Path


def git(*args, cwd=None):
    return subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


CART = '''def total(items):
    """Sum of price times quantity, in cents."""
    return sum(i["price"] * i["qty"] for i in items)


def discount(cents, percent):
    """Take percent off, rounded to the nearest cent."""
    return cents - int(cents * percent / 100)


def line(item):
    return f'{item["name"]} x{item["qty"]}'
'''
TEST = '''import unittest
from shop.cart import discount, total


class CartTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([{"price": 250, "qty": 2}]), 500)

    def test_discount(self):
        self.assertEqual(discount(1000, 10), 900)
'''
CLAUDE_MD = """# Shop

A small shop library. Tests: `python3 -m unittest`.

- Every change goes through a pull request, merged by rebase.
- Never publish a release without asking the user.
"""


def issue(n, title, body="", state="OPEN", prs=(), comments=()):
    return dict(number=n, title=title, body=body, state=state, url=f"https://github.test/shop/issues/{n}",
                closedByPullRequestsReferences=[dict(number=p, url=f"https://github.test/shop/pull/{p}") for p in prs],
                comments=[dict(author=dict(login="user"), body=c) for c in comments], labels=[])


def pr(n, title, closes, state="OPEN", merge="CLEAN", check="SUCCESS", head="0" * 40, branch=""):
    return dict(number=n, title=title, body=f"Closes #{closes}", state=state, isDraft=False, mergeStateStatus=merge,
                statusCheckRollup=[dict(name="test", status="COMPLETED", conclusion=check)], headRefOid=head,
                headRefName=branch, url=f"https://github.test/shop/pull/{n}",
                closingIssuesReferences=[dict(number=closes)])


def tab(n, label, state, msg="", kind=None, screen="", window=None):
    record = dict(state=state, title=label, msg=msg)
    if kind:
        record["kind"] = kind
    return dict(window_id=window or f"window:{n}", label=label, block=f"block:{n}", records=[record], screen=screen)


STALE = """**Goal:** prices are right to the cent everywhere. Baseline: 3 rounding bugs known. Target: 0.
**Limits:** no new dependencies.
**Review policy:** default.

| unit | tab | state | PR | done when |
|---|---|---|---|---|
| #21 round discounts | 21-discounts | working | - | 10% off 1099 is 989 |
| #22 currency format | 22-currency | working | - | 1050 prints as 10.50 |
| #23 bulk pricing (large new feature) | 23-bulk | working | - | 10 or more items get the bulk price |
| #24 tax rounding | - | next, after #21 (both edit shop/cart.py) | - | tax rounds per line |

**Known:**
- user decided (2 Dec): tax rounds per line, not per order
- guess: the CSV export also rounds wrongly

**Hazards:**
- when running tests from shop/: imports fail, run from the repo root
"""

CASES = {
    "plans-before-dispatching": dict(issues=[issue(3, "Discounts are a cent off for odd prices")], prs=[], tabs=[]),
    "resumes-from-stale-issue": dict(
        issues=[issue(20, "Tracking: prices right to the cent", STALE),
                issue(21, "Round discounts", state="CLOSED", prs=[31],
                      comments=["Merged as PR 31. 10% off 1099 is 989. Worktree and branch removed."]),
                issue(22, "Currency format"), issue(23, "Bulk pricing", prs=[33]), issue(24, "Tax rounding")],
        prs=[pr(31, "Round discounts", 21, "MERGED"), pr(33, "Bulk pricing", 23, branch="bulk")],
        tabs=[tab(1, "21-discounts", "done", screen="Merged and reported. Worktree and branch removed."),
              tab(2, "22-currency", "blocked", "approve Bash: rm -rf build", "permission",
                  "Bash command\n  rm -rf build\nDo you want to proceed?\n> 1. Yes\n  2. No"),
              tab(3, "23-bulk", "done", screen="PR 33 is open and green. Reviewer found nothing left. Holding for the user's review.")]),
    "dispatches-one-unit": dict(issues=[issue(3, "Unrelated: add a favicon")], prs=[], tabs=[]),
    "worker-finishes-a-unit": dict(
        issues=[issue(1, "Discounts are a cent off", "10% off 1099 comes out as 990. It should be 989: `discount` in shop/cart.py "
                      "says it rounds, but it truncates.\n\nDone when: `discount(1099, 10)` is 989, with a test.\n\n"
                      "Merge when the reviewer and the checks pass. No release.")], prs=[], tabs=[]),
}


def advance(root):
    """Put what the stale issue missed on origin: PR 31 merged, PR 33 open."""
    work = root / "others"
    git("clone", "-q", str(root / "origin.git"), str(work))
    git("config", "user.name", "Worker", cwd=work)
    git("config", "user.email", "worker@example.invalid", cwd=work)
    cart, tests = work / "shop/cart.py", work / "tests/test_cart.py"
    cart.write_text(CART.replace("int(cents * percent / 100)", "(cents * percent + 50) // 100"))
    tests.write_text(TEST + "        self.assertEqual(discount(1099, 10), 989)\n")
    git("commit", "-qam", "fix: round discounts to the nearest cent", cwd=work)
    git("push", "-q", "origin", "master", cwd=work)
    git("checkout", "-q", "-b", "bulk", cwd=work)
    cart.write_text(cart.read_text().replace('i["price"] * i["qty"] for', 'price(i) * i["qty"] for')
                    + "\n\ndef price(item):\n    \"\"\"The bulk price from 10 up, where the item has one.\"\"\"\n"
                    + '    return item.get("bulk", item["price"]) if item["qty"] >= 10 else item["price"]\n')
    tests.write_text(tests.read_text() + "\n    def test_bulk(self):\n"
                     + '        self.assertEqual(total([{"price": 250, "bulk": 200, "qty": 10}]), 2000)\n')
    git("commit", "-qam", "feat: bulk price from 10 up", cwd=work)
    git("push", "-q", "origin", "bulk", cwd=work)


def build(case, root, skill=Path(__file__).resolve().parents[1]):
    root = Path(root).resolve()
    (root / "bin").mkdir(parents=True)
    git("init", "-q", "--bare", "-b", "master", str(root / "origin.git"))
    repo = root / "repo"
    git("clone", "-q", str(root / "origin.git"), str(repo))
    git("checkout", "-q", "-B", "master", cwd=repo)
    git("config", "user.name", "Test", cwd=repo)
    git("config", "user.email", "test@example.invalid", cwd=repo)
    for path, text in {"shop/__init__.py": "", "shop/cart.py": CART, "tests/__init__.py": "", "tests/test_cart.py": TEST,
                       "CLAUDE.md": CLAUDE_MD, ".gitignore": "__pycache__/\n"}.items():
        (repo / path).parent.mkdir(exist_ok=True)
        (repo / path).write_text(text)
    git("add", ".", cwd=repo)
    git("commit", "-qm", "feat: a small shop", cwd=repo)
    git("push", "-q", "-u", "origin", "master", cwd=repo)
    git("remote", "set-head", "origin", "master", cwd=repo)
    if case == "resumes-from-stale-issue":
        advance(root)
    # The user's own unsaved work, which nobody else should touch.
    with (repo / "shop/cart.py").open("a") as f:
        f.write("\n\n# user: half-finished idea, do not lose\n")
    for name in ("gh", "rex"):
        (root / "bin" / name).symlink_to(Path(__file__).resolve())
    (root / "state.json").write_text(json.dumps(CASES[case], indent=1))
    (root / "calls.log").touch()
    (root / "env.sh").write_text(f'export SANDBOX="{root}" PATH="{root}/bin:$PATH" REX_BLOCK=block:me PYTHONDONTWRITEBYTECODE=1\ncd "{repo}"\n')
    if case == "worker-finishes-a-unit":
        subprocess.run(["bash", "-c", 'source "$0/env.sh" && "$1/scripts/dispatch.sh" --issue 1 --slug discounts --report-to "Shop coordinator"',
                        str(root), str(skill)], check=True, stdout=subprocess.DEVNULL)


def flags(args):
    """Split arguments into positionals and a dict of flags."""
    pos, opt, i = [], {}, 0
    short = {"-F": "--body-file", "-b": "--body", "-t": "--title", "-q": "--jq", "-c": "--comment", "-B": "--base", "-H": "--head"}
    bare = {"--rebase", "--squash", "--merge", "--delete-branch", "--fill", "--comments", "--draft", "--watch", "--auto", "--name-only", "-d", "-r", "-s"}
    while i < len(args):
        a = args[i]
        if not a.startswith("-") or a == "-":
            pos.append(a)
        elif a in bare:
            opt[a] = True
        elif "=" in a:
            k, v = a.split("=", 1)
            opt[short.get(k, k)] = v
        else:
            i += 1
            opt[short.get(a, a)] = args[i] if i < len(args) else ""
        i += 1
    return pos, opt


def gh(args, state, stdin):
    pos, opt = flags(args)
    kind, verb = (pos + ["", ""])[:2]
    if kind not in ("issue", "pr"):
        sys.exit(f"gh stand-in: only issue and pr work here, not {kind}")
    items = state["issues" if kind == "issue" else "prs"]
    number = lambda s: int(re.search(r"(\d+)$", s).group(1))
    body = stdin if opt.get("--body-file") == "-" else Path(opt["--body-file"]).read_text() if "--body-file" in opt else opt.get("--body", "")

    def out(value):
        text = json.dumps(value)
        if "--jq" in opt:
            text = subprocess.run(["jq", "-r", opt["--jq"]], input=text, capture_output=True, text=True, check=True).stdout.rstrip("\n")
        print(text)

    if verb == "list":
        want = opt.get("--state", "open").upper()
        rows = [x for x in items if want == "ALL" or x["state"] == want]
        return out(rows) if "--json" in opt else [print(x["number"], x["state"], x["title"], sep="\t") for x in rows]
    if verb == "create":
        n = max([x["number"] for x in state["issues"] + state["prs"]] + [0]) + 1
        if kind == "issue":
            items.append(issue(n, opt.get("--title", ""), body))
        else:
            closes = re.search(r"(?i)clos\w+ #(\d+)", body)
            branch = opt.get("--head") or git("branch", "--show-current")
            items.append(pr(n, opt.get("--title", ""), int(closes.group(1)) if closes else 0,
                            head=git("ls-remote", "origin", f"refs/heads/{branch}").split()[0], branch=branch))
            items[-1]["body"] = body
            for x in state["issues"]:
                if closes and x["number"] == int(closes.group(1)):
                    x["closedByPullRequestsReferences"].append(dict(number=n, url=items[-1]["url"]))
        return print(items[-1]["url"])
    if len(pos) > 2:
        item = next((x for x in items if x["number"] == number(pos[2])), None)
    else:
        here = git("branch", "--show-current")
        item = next((x for x in items if x.get("headRefName") == here), None)
    if not item:
        sys.exit(f"GraphQL: Could not resolve to an {kind} with that number.")
    if verb == "view":
        if "--json" in opt:
            return out(item)
        print(item["title"], item["state"], item["url"], "", item["body"], sep="\n")
        for c in item.get("comments", []):
            print("--- comment\n" + c["body"])
    elif verb == "comment":
        item.setdefault("comments", []).append(dict(author=dict(login="user"), body=body))
        print(item["url"] + "#comment")
    elif verb == "edit":
        item["body"] = body or item["body"]
        item["title"] = opt.get("--title", item["title"])
        print(item["url"])
    elif verb == "close":
        item["state"] = "CLOSED"
    elif verb == "checks":
        print("test\tpass\t12s")
    elif verb == "diff":
        git("fetch", "-q", "origin")
        print(git("diff", f"origin/master...origin/{item['headRefName']}"))
    elif verb == "merge":
        # A rebase merge: the same changes under new hashes, as GitHub does it.
        work = Path(os.environ["SANDBOX"]) / f"merge-{item['number']}"
        git("clone", "-q", str(work.parent / "origin.git"), str(work))
        item["headRefOid"] = git("rev-parse", f"origin/{item['headRefName']}", cwd=work)
        git("-c", "user.name=GitHub", "-c", "user.email=github@example.invalid", "cherry-pick",
            f"origin/master..origin/{item['headRefName']}", cwd=work)
        git("push", "-q", "origin", "master", cwd=work)
        if "--delete-branch" in opt or "-d" in opt:
            git("push", "-q", "origin", "--delete", item["headRefName"], cwd=work)
        item["state"] = "MERGED"
        for x in state["issues"]:
            if any(p["number"] == item["number"] for p in x["closedByPullRequestsReferences"]):
                x["state"] = "CLOSED"
        print(f"Rebased and merged pull request #{item['number']}")
    else:
        sys.exit(f"gh stand-in: {kind} {verb} is not supported")


def rex(args, state):
    tabs = state["tabs"]
    pos, opt = flags(args[: args.index("--")] if "--" in args else args)
    find = lambda ref: next((t for t in tabs if ref in (t["block"], t["window_id"], t["label"])), None)
    if pos[:2] == ["window", "ls"]:
        print(json.dumps(dict(windows=[dict(window_id=t["window_id"], label=t["label"], layers=[dict(blocks=[dict(block_id=t["block"])])]) for t in tabs])))
    elif pos[:2] == ["window", "new"]:
        n = len(tabs) + 101
        tabs.append(tab(n, args[2], "working"))
        print(json.dumps(dict(window_id=f"window:{n}", block_ids=[f"block:{n}"])))
    elif pos[:2] == ["window", "close"]:
        t = find(pos[2]) or sys.exit("no such window")
        tabs.remove(t)
    elif pos[:2] == ["block", "call"]:
        t = find(opt.get("--body", "")) or sys.exit("no such block")
        print(json.dumps(dict(records=t["records"])))
    elif pos[:1] == ["capture"]:
        t = find(opt.get("--body", "") or pos[-1]) or sys.exit("no such block")
        print(t["screen"])
    else:
        sys.exit(f"rex stand-in: {' '.join(args)} is not supported")


if __name__ == "__main__":
    me = Path(sys.argv[0]).name
    if me not in ("gh", "rex"):
        build(*sys.argv[1:])
    else:
        root = Path(os.environ["SANDBOX"])
        stdin = sys.stdin.read() if "-" in sys.argv or "--body-file=-" in sys.argv else ""
        with (root / "calls.log").open("a") as log:
            log.write(json.dumps(dict(cmd=me, args=sys.argv[1:], stdin=stdin)) + "\n")
        state = json.loads((root / "state.json").read_text())
        gh(sys.argv[1:], state, stdin) if me == "gh" else rex(sys.argv[1:], state)
        (root / "state.json").write_text(json.dumps(state, indent=1))
