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
