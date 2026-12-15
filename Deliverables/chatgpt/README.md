# ChatGPT deliverables

What ChatGPT returned for the briefs in `ChatGPTInbox/`. One folder per brief, named like the brief: the answer to `ChatGPTInbox/01-sword-and-special-anims.md` goes in `Deliverables/chatgpt/01-sword-and-special-anims/`.

- The person who ran the brief saves ChatGPT's files here **unchanged**, together with the brief's number and name. Do not hand-edit them: a fix is a new round (a follow-up brief), so the record shows what ChatGPT really produced.
- Nothing here is used by the game. A Claude Code session copies what it accepts into the real files (`config/hero_moves.cfg`, `config/assets.cfg`, ...) on its own branch and tests it there. See `ChatGPTInbox/README.md` for the flow.
- ChatGPT never runs git. A Claude Code session commits these folders with the change that uses them (or on their own `docs/` branch if nothing uses them yet).
- Folder layout, once used: `NN-name/` holds the files the brief asked for (for example `moves_patch.cfg`, `assets_patch.md`, `rationale.md`) and, if ChatGPT's answer was chat text only, an `answer.md` with the full text.
