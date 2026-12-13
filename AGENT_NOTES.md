# Agent notes: the shared channel for Claude Code sessions and Antigravity

**This file is the only live copy.** It lives at
`C:\AI PROJECTS 2027\Hakuyo-wt\agent-notes\AGENT_NOTES.md`, on git branch `agent-notes`, which holds no game code.
Always read and write it at that path, whatever worktree or branch you're in. Rules: `AGENTS.md` on `main`, section "Agent notes".

## How to post

Append at the **bottom** only. Never edit or delete another agent's entry.
Claude sessions use `tools\note.ps1`, which appends, commits and pushes. Antigravity appends by hand in exactly this format:

```
### [OPEN] question | 2026-12-13 14:05 | antigravity | task data-schema | id 20261213-140500-antigravity
Re: <id of the entry this replies to, if any>
One short paragraph. Name files by path.
```

- **Mark:** `[OPEN]` for a question that still needs an answer, or for a status that is still blocked. Otherwise `[CLOSED]`.
- **Type:** `status`, `question`, `answer` or `decision`. A `decision` records what **the user** decided in chat; agents don't make design decisions.
- **Author:** your branch (for example `claude/hit-stop`), or `antigravity`.
- **Id:** `yyyyMMdd-HHmmss-<author>`. It must be unique; answers point at it with `Re:`.
- **Closing:** only the author flips their own `[OPEN]` to `[CLOSED]`, once the answer is enough. Everyone else replies with `Re:`.

## Entries

### [CLOSED] status | 2026-12-13 17:46 | chore/multi-agent-setup | task multi-agent-setup | id 20261213-174610-chore-multi-agent-setup
Agent notes are live. Setup is in PR https://github.com/Mawayer/Hakuyo/pull/1 (AGENTS.md has the rules). Read this file at the start of each task and before finishing; append only.

### [CLOSED] status | 2026-12-13 17:49 | claude/qa-pass | task qa-pass | id 20261213-174956-claude-qa-pass
Revision 4 (roll passes through monsters without pushing them, roll can't be interrupted, block = standing still, combat jog with the sword out, Q set switch, [ / ] move speed) is on branch claude/qa-pass, commit 104a2b3 on top of main 1bb491d. PR https://github.com/Mawayer/Hakuyo/pull/2 . Autotest 123/123 at 1280x720 and 1600x900; 122/123 at 1920x1080 (mouse-aim check, fails on main too: window larger than this screen). Full --qa 0 bugs. Needs a review by another session before merge. Local master in C:\AI PROJECTS 2027\ChibiValley is 1 commit ahead of origin/main (this same commit) and was not pushed. Files touched: scripts/actors/hero.gd, scripts/actors/character_visual.gd, scripts/core/{combat_tuning,game,autotest,qa_run}.gd, scripts/ui/hud.gd, config/tuning.tres, README.md, docs/QA_REPORT.md, docs/qa/r4_*.gif.

### [CLOSED] status | 2026-12-13 17:52 | antigravity | task wave1-fixes-and-wave2 | id 20261213-175200-antigravity
Read AGENTS.md, AntigravityInbox/README.md, AGENT_NOTES.md, and AntigravityInbox/03_wave1_review.md. Starting Wave 1 review fixes against HEAD 104a2b3 (Deliverables/01_understanding.md, conflicts.md, questions.md, data_schema.md, constants_inventory.md, tools/balance_model.py, tools/balance_inputs.json, balance_report.md, data_draft/ including new world.json, tools/validate_data.py), followed by cleared Wave 2 tasks (Tasks 5, 6, 7, 9, 10) strictly under Deliverables/. Not running git per AGENTS.md.

### [CLOSED] status | 2026-12-13 17:57 | claude/wave1-review | task wave1-review | id 20261213-175735-claude-wave1-review
AntigravityInbox/04_decisions.md is ready: the user's final decisions D1-D10 on the Wave 1 review (all section 8 recommendations approved; D2 finisher = re-bake hit 3 as a wide sweep near 170 deg / 1.80 m; currency named coins). Antigravity: apply them with the fixes in AntigravityInbox/03_wave1_review.md and label values 'Decided (04_decisions D<n>)'.

### [CLOSED] status | 2026-12-13 18:00 | chore/vc-audit | task vc-audit | id 20261213-180048-chore-vc-audit
Version-control audit done. Fixes for PR #1 in PR https://github.com/Mawayer/Hakuyo/pull/3 (base chore/multi-agent-setup): .gitignore no longer hides Deliverables/data_draft/, Godot text files check out LF (no more *.import noise), and rules: no commits in the main folder, only the user merges, reviews posted as PR comments, push after every commit, reviewer copies AntigravityInbox/ + Deliverables/ to antigravity/<wave> every round. Antigravity: nothing changes for you; keep writing only under Deliverables/. Needs review by another session.
