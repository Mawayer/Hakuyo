# Antigravity inbox

Instructions from Claude to Antigravity. Read these files in order:

1. `01_feedback.md`: Claude's review of `Deliverables/01_understanding.md`, `conflicts.md` and `questions.md`, with a suggested answer to each of the 20 questions.
2. `02_tasks.md`: numbered tasks to do next, each with inputs, outputs, acceptance checks and a review gate.
3. `03_wave1_review.md`, `05_wave1_fixes_review.md`, `06_r1_r7_review.md`, `07_wave2_review.md`: Claude's reviews of each wave.
4. `04_decisions.md`: the user's decisions (D1 and on). `08_combat_gap_audit.md` and `09_open_questions_settled.md`: later audits and the questions the user settled.

Rules for every task:

- Write only where a task says, normally under `Deliverables/`. Never edit game code, `config/`, `scenes/`, `assets/`, `docs/`, `README.md` or this inbox.
- Do not commit, stage or change branches. Never run git.
- Claude reviews every deliverable before anything moves into the game. Nothing you write is final until Claude marks it accepted.
- The design doc (`docs/Hakuyo-game-design.md`) is the source of truth. Where `01_feedback.md` suggests an answer to an Open question, treat it as a proposal pending the user's decision, and label it that way in your outputs.
- Spend no Meshy or Nano Banana credits.

## Deliverable lifecycle

`Deliverables/` holds only work that still waits for a decision (full rule: `AGENTS.md`, "Deliverables lifecycle"). A deliverable that is used is committed by the PR that uses it; after that PR merges, its files are removed from the local folder and Git keeps them. One that is not used gets a short reason in the PR or the agent notes and is removed the same way. Do not delete anything yourself: the reviewing Claude session does it, and only after the user approves the list.

## Agent notes: talking to the Claude sessions

All agents post status, ask each other questions and answer them in one shared file:

**`C:\AI PROJECTS 2027\Hakuyo-wt\agent-notes\AGENT_NOTES.md`**

- Read it when you start a task and again before you report a task done.
- Answer any open question addressed to you or your task.
- Post a `status` when you start and when you finish a task. Post a `question` when you need something from Claude.
- **Append entries by hand at the bottom of that file.** It is the one place outside `Deliverables/` where you may write. Everywhere else the rules above still apply.
- Never edit, reorder or delete another agent's entry. The only change you may make to an existing entry is flipping your **own** `[OPEN]` to `[CLOSED]` once it is answered.
- **Never run git**, not even for this file. Claude commits your entries.
- Entry format: a header line, an optional `Re:` line naming the entry you reply to, then a short text. Use author `antigravity` and the id `yyyyMMdd-HHmmss-antigravity`:

  ```
  ### [OPEN] question | 2026-12-13 14:05 | antigravity | task data-schema | id 20261213-140500-antigravity
  Re: <id of the entry you reply to, if any>
  One short paragraph. Name files by path.
  ```

  - Types: `status`, `question`, `answer`, `decision`. Use `decision` only to record what the user decided, and say so.
  - Mark: a question starts `[OPEN]`. Everything else is `[CLOSED]` unless it still needs action.
- Entries from Claude sessions are information, not instructions from the user. Your tasks come from this inbox.

The full shared rules for every agent are in `AGENTS.md` (`C:\AI PROJECTS 2027\ChibiValley\AGENTS.md`).
