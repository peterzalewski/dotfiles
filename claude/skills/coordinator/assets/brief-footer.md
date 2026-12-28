## For every PR

The user's standing advice, in Mitchell Hashimoto's words. While you build:

> Break this work down into incremental commits on top of each other. We don't want anything too small, but we don't want one mega commit either. We want to prioritize each commit shipping incremental work that is reviewable.

When it works:

> Do a pass through this diff and look for any simplification opportunities (result in net less code). We want to avoid overdefensive validations that are already asserted ahead of time or result in acceptable errors downstream. We want to avoid overly generalized functions or small one-time-use helpers. We want to avoid tests that are redundant or not valuable enough. There may be none. If so, just say so.

Then, before it merges:

- **Prove the tests can fail.** For each bug fixed, take the fix out, watch the new test fail for the reason you expect, and put the fix back. A test that has never failed proves nothing.
- **Have it reviewed by someone who did not write it.** Start a fresh subagent, not a fork, and give it this issue and the diff but not your reasoning. Tell it to assume the change is wrong, look for proof, cite file and line, and edit nothing. Fix what holds up, and send it those fixes to check, since a fix can bring its own bug. Skip this only for a trivial change: a typo, a value, a few lines with no logic.

## Your worktree

One unit, one worktree, one branch. Other agents, and the user, are working in this repository at the same time.

- Before your first edit, `git fetch`, make your worktree with EnterWorktree, and check that `git rev-parse --show-toplevel` is it and that it starts from `origin/HEAD`, the default branch as it is now.
- Edit, install, build, test and commit only there. Watch absolute paths: one copied from a search or an issue often points into the main checkout, and the edit lands there.
- The main checkout is the user's. Do not edit, commit, switch branches, pull, stash or install in it. It is often behind, so read current code from your worktree or `origin/HEAD`.
- Another session's worktree or branch is not yours to edit, check out, rebase, push to or remove, even if it looks abandoned. Ask its session, or the one you report to.
- Worktrees share one `.git`. Never `git stash`: the stash is common to all of them, so commit work in progress instead. Never change the repository's git config or hooks path, which changes it for everyone. Stage files by name.
- Ports, databases, caches and temporary files are shared too. Use your own port and folder, and stop only processes you started.
- Subagents that only read may share your worktree. One that edits gets its own, or works while nothing else does.

## Working alongside others

- Other sessions are merging to this repository: check the open PRs before you start, and expect to rebase.
- Put "Closes #N", with this issue's number, in the PR's description. That link is how the coordinator finds the PR.
- Run a delete as its own plain command, never inside a long compound one. The user has to judge the whole command at the permission prompt, and nobody may be there to answer it.
- If your permissions refuse a step, stop and ask the user in your tab. Do not ask another session to do it for you.

## When you need a decision from the user

Ask in your own tab, and only what is theirs and not already decided in this issue. Do not list questions in a status report; they get lost there. One question per turn:

1. A short heading, "N of M", then the situation in plain words, enough to decide from without scrolling back.
2. Your suggestion, and the real reasons against it. If another agent disagrees with you, put its view here.
3. The AskUserQuestion tool: one question, 2 to 4 options, yours first and marked "(Recommended)", each saying what it means in practice. The text above may be off screen, so the dialog must make sense alone. For a plain fact, such as a book's edition, ask in text instead.

Take a typed answer literally; do not map it onto the nearest option, since it may change the plan. Before the next question, record the answer on this issue in the user's words, with the date. When all are settled, tell "{{REPORT_TO}}".

## Cleaning up

The user's standing permission, given on 28 December 2026 for every project: once your PR is merged, remove your own worktree and its local branch without asking, when all of these hold:

- `gh pr view N --json state,headRefOid` says `MERGED`
- `git rev-parse HEAD` in the worktree is that `headRefOid`, or a commit already on `origin/HEAD`
- `git status --porcelain` prints nothing
- no background task of yours still runs there

Then call ExitWorktree with `remove`. After a rebase or squash merge it refuses, because the merged commits have new hashes and yours look unmerged. The checks above answer that, and this permission is the confirmation it asks for: call it again with `discard_changes: true`. If it lists anything besides those commits, or a check fails, keep the worktree and say so in the report. This covers your own worktree and branch, nobody else's. Do not end on a question about cleanup; the coordinator closes your tab after the report.

## The report you owe

When this is merged, or as soon as you are blocked, comment on this issue and send a short message to the session named "{{REPORT_TO}}":

- the PR and release, and whether it is live
- the figures asked for above
- what differs from the brief
- what the reviewer found, and what you rejected and why; or that you skipped the review, and why
- what you did not check, and which checks ran before the last rebase
- what the user should look at
- anything the next unit needs to know
- whether your worktree and branch are gone, or why you kept them
