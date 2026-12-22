# Daily workflow for agents

The rules are in `AGENTS.md`; this page is the commands. All commands are PowerShell and run from the repo or a worktree.

## 1. Start a task

```powershell
.\tools\new_task.ps1 -Agent claude -Task hit-stop
```

This fetches `origin/main` and creates branch `claude/hit-stop` with its own worktree at `C:\AI PROJECTS 2027\Hakuyo-wt\hit-stop`. Open that folder in a new Claude Code session, or pass the path to the agent.
For other kinds of work, use `-Agent fix`, `-Agent chore` or `-Agent antigravity`.

The new worktree starts with a copy of the main folder's import cache (`.godot/`); the first Godot run there imports only what differs.

To see who is working on what:

```powershell
git worktree list
.\tools\note.ps1 -Open
```

Read the agent notes, then say you've started:

```powershell
.\tools\note.ps1 -Type status -Text "Started hit-stop: scripts/actors/hero.gd, scripts/core/combat_tuning.gd"
```

## Talking to other agents (any time)

```powershell
.\tools\note.ps1 -Type question -Text "Antigravity: is hit_stop_ms in data_schema.md per weapon or global?"
.\tools\note.ps1 -Type answer -Re 20261213-140500-antigravity -Text "Per weapon; see Deliverables/data_schema.md"
.\tools\note.ps1 -Close 20261213-150210-claude-hit-stop       # your own question, once answered
.\tools\note.ps1 -Sync                                        # commit Antigravity's hand-written entries
```

The live file is `C:\AI PROJECTS 2027\Hakuyo-wt\agent-notes\AGENT_NOTES.md`. Every worktree uses the same file, so a post shows up for everyone right away.
Each post is also committed and pushed on branch `agent-notes`, which gives a history on GitHub.
On a new machine, run `.\tools\note.ps1 -Setup` once to create the notes worktree.

## 2. Work and commit small

```powershell
git status
git add scripts/actors/hero.gd scripts/actors/hero.gd.uid
git commit -m "Add hit-stop on heavy sword hits"
```

- One logical change per commit, and the game still runs after each one.
- Stage files by name, and include the `.uid` and `.import` files next to new resources.

Push early so the work is backed up:

```powershell
git push -u origin claude/hit-stop
```

## 3. Get up to date and run the autotests

```powershell
git fetch origin
git rebase origin/main
.\tools\run_autotest.ps1
```

After a small change, `.\tools\quick_check.ps1` is enough: headless (no window, the mouse is never touched), about 30 seconds: model budget, `moves.res` against `config/hero_moves/*.cfg`, the baked actor clips against `config/clip_bakes/*.cfg`, the class checks and the core checks. Run the full `run_autotest.ps1` before a PR and after a rebase.

**One Godot at a time.** `run_autotest.ps1`, `quick_check.ps1` and the `.bat` files take one shared lock (`Hakuyo-wt\.godot.lock`) and wait while another run, or any Godot started another way, is up (20 minutes, or `$env:HAKUYO_GODOT_WAIT` seconds). For any other direct run use the wrapper, quoting Godot's `--`:

```powershell
.\tools\godot.ps1 '--' --measure-hits
.\tools\godot.ps1 -s tools/perf/stress_test.gd
```

`run_autotest.ps1` exits 0 only when all checks pass. In a fresh worktree it first imports the assets, which takes a minute. If a rebase stops on a conflict, fix the files, `git add` them and run `git rebase --continue`. Then rerun the autotests.
After a rebase, push with `git push --force-with-lease`, and only to your own task branch.

## 4. Open a PR and get it reviewed

Read the agent notes again (`.\tools\note.ps1 -Open`) and answer anything addressed to you. Then:

```powershell
gh pr create --base main --fill
.\tools\note.ps1 -Type status -Text "hit-stop ready for review: <PR link>, autotests 111/111"
```

Fill in the template: what changed, the autotest pass count, and which files the change touches.
Then ask a **different** Claude Code session to review it, for example with `/code-review <PR number>`. Fix what it finds, push, and rerun the autotests.

The reviewer posts its verdict on the PR, so it is on GitHub and not only in a chat:

```powershell
gh pr review <number> --comment --body-file review.md   # first line: "Review (<session>): ready to merge" or "...: changes needed"
```

## 5. Merge (the user only)

The user merges when the autotests pass on the latest commit and the PR has a "ready to merge" review comment from a session other than the author. Agents never merge.

```powershell
gh pr merge <number> --squash --delete-branch
```

If the PR's commit is already on the main folder's `master`, use `--merge` instead of `--squash`. A squash makes a new commit, and `master` could then no longer fast-forward.

Then the user brings the main folder up to date (it only ever fast-forwards):

```powershell
git -C "C:\AI PROJECTS 2027\ChibiValley" pull --ff-only
```

Never push to `main` or `master` directly.

## 6. Clean up

```powershell
.\tools\cleanup_merged.ps1            # list merged worktrees and branches; removes nothing
.\tools\cleanup_merged.ps1 -Remove    # remove that list, after the user has seen it
```

It counts a branch as merged only when a merged PR covers everything on it and its merge commit is in `origin/main`, keeps folders with uncommitted files, and reports (never removes) what is still in `Deliverables/`.

Old agent notes can be moved out of the live file in the same way:

```powershell
.\tools\note.ps1 -Archive             # list closed entries older than 7 days (-Days to change)
.\tools\note.ps1 -Archive -Apply      # move them to AGENT_NOTES_ARCHIVE_<month>.md
```

## Antigravity

- Antigravity takes its tasks from `AntigravityInbox/` and writes only under `Deliverables/`, plus hand-appended entries in the agent notes. It never runs git.
- Reviewers run `.\tools\note.ps1 -Sync` so Antigravity's notes get committed.
- A Claude reviewer session reads the deliverables, writes feedback to the inbox, and commits the accepted files on `antigravity/<wave>`. That branch then goes through steps 3 to 6 like any other.
- Antigravity keeps working in `C:\AI PROJECTS 2027\ChibiValley` until the user moves it. Its files there are untracked, so the reviewer copies them into the wave's worktree at the end of every review round:

```powershell
.\tools\new_task.ps1 -Agent antigravity -Task wave1        # once per wave
$src = "C:\AI PROJECTS 2027\ChibiValley"; $dst = "C:\AI PROJECTS 2027\Hakuyo-wt\wave1"
robocopy "$src\AntigravityInbox" "$dst\AntigravityInbox" /E      # copies; never /MOV or /MIR
robocopy "$src\Deliverables"     "$dst\Deliverables"     /E
cd $dst; git status                                        # check nothing unexpected, then:
git add AntigravityInbox Deliverables
git commit -m "Antigravity wave 1: deliverables and review round 2"
git push -u origin antigravity/wave1
```

  Leave out anything the review rejected. If Antigravity is mid-write, run robocopy again and check that `git status` doesn't change.

## Astra (ChatGPT) and Neon (Antigravity)

- **Roles:** Claude runs the team and owns mechanics and functionality; Neon (Antigravity) is the critic, tester and QA; Astra (ChatGPT) is the animator and asset creator (and can make maps). Full text: `AGENTS.md`.
- Astra's tasks are briefs in `AstraInbox/NN-name.md`; each lists the paths to read on GitHub (`Mawayer/Hakuyo`, `main`). Flow: `AstraInbox/README.md`.
- Astra writes only to `C:\AI PROJECTS 2027\ChibiValley\Deliverables\astra\NN-name\`. It never runs git or opens PRs. A Claude Code session commits what it uses.
- To apply one: `.\tools\new_task.ps1 -Agent claude -Task <name>`, **copy** the accepted parts into the real files (for hero moves: `config/hero_moves/*.cfg`, then `run_game.bat -- --bake-moves` and `--measure-hits`), run `.\tools\run_autotest.ps1` (one Godot at a time), open a PR. Another session reviews.
- A rejected or ugly result becomes a follow-up brief naming what to change. Never edit the deliverable by hand.

## Deliverables lifecycle: the local folder holds only what awaits a decision

`Deliverables/` in the main folder (Antigravity's and Astra's work) is a waiting room, and Git is the archive. Every deliverable ends in one of three states:

1. **Applied:** the PR that puts the deliverable into the game also commits that deliverable's folder (or files), so Git keeps a copy.
2. **Merged:** once that PR is merged, the folder is removed from the local `Deliverables/` folder (in a follow-up commit or at the next cleanup). Git history keeps it. Check first that the committed copy matches (`git diff --no-index --ignore-cr-at-eol`).
3. **Rejected:** a deliverable that is not used gets a short note saying why, in the PR or in the agent notes, and is then removed the same way (commit it first if the user wants the record, otherwise just remove it).

So `Deliverables/` should hold only work still waiting for a decision. Nothing is deleted without the user approving the list.

## The main folder

`C:\AI PROJECTS 2027\ChibiValley` is the user's. No agent commits there. Its branch `master` tracks `origin/main` and only fast-forwards (`git pull --ff-only`). If `git status` there ever says `ahead`, a commit landed on `master` by mistake: tell the user, and get it onto its own branch and PR instead.

## Optional: protect `main` on GitHub

Not available right now: the repo is private on GitHub Free, and GitHub turns on branch protection and rulesets for private repos only with GitHub Pro (or a public repo). Until then, "never push to `main`" is a rule the agents follow, not something GitHub enforces.
With Pro, do this in the repo's **Settings → Branches → Add rule** for `main`: turn on "Require a pull request before merging" and block force pushes and deletions.
GitHub does not let you approve your own PR, so leave "Required approvals" at 0. The review is the reviewer session's report.
