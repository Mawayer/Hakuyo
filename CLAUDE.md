@AGENTS.md

## Claude Code specifics

- At the start of a task and before finishing, read `C:\AI PROJECTS 2027\Hakuyo-wt\agent-notes\AGENT_NOTES.md` (or run `tools\note.ps1 -Open`). Post with `tools\note.ps1`, never by editing the file by hand.
- Start each code task in its own worktree (`tools/new_task.ps1`). Never commit in `C:\AI PROJECTS 2027\ChibiValley` (the main folder, branch `master`): it is the user's and only fast-forwards to `origin/main`.
- Push after every commit. Never merge a PR: the user does.
- When you review a PR, post your verdict on it with `gh pr review <n> --comment`.
- Before you open a PR, run `tools/run_autotest.ps1` and quote the result.
- A review is done by a different session (for example `/code-review`) than the one that wrote the change.
- When you review Antigravity work, read `Deliverables/`, write feedback to `AntigravityInbox/`, and commit the accepted files on `antigravity/<wave>`.
- The team: Claude (you) runs it and owns mechanics and functionality; Neon (Antigravity) is the critic, tester and QA; Astra (ChatGPT) is the animator and asset creator. Astra's briefs are in `AstraInbox/`, its answers in `Deliverables/astra/`. You write briefs and apply accepted answers on your own branch; see `AGENTS.md` and `AstraInbox/README.md`.
- How to work (testing, scope, visual passes): "Working style" in `AGENTS.md`.
- Daily commands: `docs/WORKFLOW.md`.

## Tips

- **One Godot at a time** on this PC. Use `tools/run_autotest.ps1`, `tools/quick_check.ps1` or `tools/godot.ps1` (they share a lock and wait), never the `.exe`.
- **A second PR touching `config/assets.cfg` or `moves.res`** (after another one merged): rebase, then re-bake and re-measure instead of hand-merging: `.\tools\godot.ps1 '--' --bake-moves`, then `.\tools\godot.ps1 '--' --measure-hits`.
- **Stale `.godot/` cache** (missing classes or resources after a pull or in a new worktree): `.\tools\godot.ps1 --headless --import`.
- **Every PR updates the game bible chapter it touches** (`Deliverables/design/game-bible/`, then `python build.py` there).
