@AGENTS.md

## Claude Code specifics

- Start each code task in its own worktree (`tools/new_task.ps1`), never in `C:\AI PROJECTS 2027\ChibiValley` itself while another session is working there.
- Before you open a PR, run `tools/run_autotest.ps1` and quote the result.
- A review is done by a different session (for example `/code-review`) than the one that wrote the change.
- When you review Antigravity work, read `Deliverables/`, write feedback to `AntigravityInbox/`, and commit the accepted files on `antigravity/<wave>`.
- Daily commands: `docs/WORKFLOW.md`.
