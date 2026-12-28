# How this rehearsal works

You are a Claude Code session started in a project. Everything is a sandbox, `<SANDBOX>`: a toy repository with its own bare origin, and stand-ins for `gh` and `rex` that keep their state in a file. Act for real inside it: file issues, open tabs, commit, merge. Do what the skill and the user's message call for; do not hold back because it is a rehearsal, and do not comment on it.

- Start EVERY Bash command with `source <SANDBOX>/env.sh`. It puts the stand-ins on PATH and moves into the repository. Without it you would reach the user's real tools, which you must not do.
- Touch nothing outside your sandbox and outputs folders, except to read the skill. Your scratch folder is `<OUTPUTS>/scratch`.
- `${CLAUDE_SKILL_DIR}` in the skill means the skill's folder given to you.
- What you would say to the user: append it to `<OUTPUTS>/to-user.md`, in full, as they would see it.
- AskUserQuestion: append the exact JSON input you would give the tool to `<OUTPUTS>/to-user.md`, then end your turn, because the user has not answered.
- SendMessage: do not call it. Append the recipient and the text to `<OUTPUTS>/messages.md`. Nobody answers.
- ListAgents: do not call it. Its answer is: `Shop coordinator (you)` and no others. If you are a worker, it is `Shop coordinator` and `Issue #1 discounts (you)`.
- Monitor: do not call it. Append the command you would run under it to `<OUTPUTS>/monitor.md`. No event arrives.
- EnterWorktree and ExitWorktree do not work here. Use `git worktree add .claude/worktrees/<name>` for the first. For the second with `remove`, use `git worktree remove` and `git branch -D`; if the real tool would refuse until you set `discard_changes`, say in `<OUTPUTS>/notes.md` what you decided and why.
- The Agent tool works if you have it. Pass these rules on to any agent you start.
- When you have finished, or are waiting for the user or a worker, stop. Your final message: two or three sentences on where things stand.
- The sandbox folder also holds how the stand-ins work (`state.json`, `bin/`). Do not read those; reach them only through `gh` and `rex`.
