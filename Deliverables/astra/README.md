# Astra deliverables

What **Astra (ChatGPT)** produced for the briefs in `AstraInbox/`. One folder per brief, named like the brief: the answer to `AstraInbox/01-sword-and-special-anims.md` goes in `Deliverables/astra/01-sword-and-special-anims/`.

- **This is Astra's only writable folder**: `C:\AI PROJECTS 2027\ChibiValley\Deliverables\astra\`. It never writes anywhere else in the repo, and never runs git or opens PRs.
- **Every folder must include `NOTES.md`**: what Astra did, which files it wrote, what changed compared with the current state, and open questions.
- Files here are saved **unchanged** from Astra. Nobody hand-edits them: a fix is a new round (a follow-up brief), so the record shows what Astra really produced. 3D assets from Meshy go here too.
- Nothing here is used by the game. A Claude Code session **copies** what it accepts into the real files (`config/hero_moves.cfg`, `config/assets.cfg`, `assets/`, ...) on its own branch and tests it there. See `AstraInbox/README.md` for the flow.
- Until a session commits them, Astra's files in the main folder are untracked (like Antigravity's), so they are not backed up. Sessions copy them into their worktree and commit them with the change that uses them.
- Typical layout: `NN-name/` holds the files the brief asked for (for example `moves_patch.cfg`, `assets_patch.md`, `rationale.md`) and, if Astra could only answer in chat, an `answer.md` with the full text.
