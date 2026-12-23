# Deliverables/ cleanup proposal (2026-12-20)

## Status, 2026-12-23 (Lior asked for the cleanup)
| Item | State |
| --- | --- |
| A. Regenerable caches | **Done** for every pack except 38, 39, 40a, 41, 42 and 42b, which were left as they are. |
| B. Already merged | **Done**: `08`, `09`, `one_handed_pike_plan.md`, `test-audit/`, `robust-workflow-plan/`, `legacy-retire-review/`. |
| C. Exact duplicates | **Open.** Inside packs that are not fully integrated, so it needs a per-group look. |
| D. Keep until applied | Applied code drafts were removed. `code/` now holds `kite-shield`, `open-world`, `dungeon-difficulty` and `hero-split`. |
| E1, E2. README and links | **Done.** |
| E3. Lore decision numbers | Renumbered in `design/lore-class-choice/changes.md`, not committed yet. |
| E4, E5. Crystal Flurry, draft stack | **Done**: that draft is in the game (PR 62) and was removed. |

The text below is the Dec 20 proposal as written.

Proposal only. Nothing has been deleted. Sizes are from a scan today plus Neon's audit (`deliverables_qa_2026-12-19.md`). Total is about 1.57 GB; `astra/` is 99% of it.

## A. Safe to delete: regenerable caches (about 310 MB, no authored content)
| Path | Size | Why |
|---|---|---|
| every nested `.godot/` under `astra/*/` (20 of them, e.g. `22-coast-to-cave/.godot`, `*/Journey/.godot`, `*/Nave/.godot`) | ~139 MB | Godot import cache, rebuilt on open |
| every nested `cache/` (59, e.g. `19-living-cave/cache` 8.9 MB, `21-nave-headroom/cache` 8.6 MB, `*/Control/Journey/cache`) | ~173 MB | shader and user-data caches |
| `astra/17-npcs/.diagram-profile/` | 9.4 MB | stray Chromium profile, 172 files |
| `.codex-attachments/` | 0.1 MB | Codex scratch |

Most of the 154 paths over 260 characters are inside these `cache/shader_cache/` folders. Deleting A removes most of them (Windows may need `\\?\` or `robocopy /MIR` from an empty folder to remove them).

## B. Already merged, so Git has them (about 1.3 MB)
Verify the committed copy matches (`git diff --no-index --ignore-cr-at-eol`), then delete:
- `astra/08-pike-clip` 0.15 MB
- `astra/09-swordsman-run-arms` 1.1 MB
- `design/one_handed_pike_plan.md`
- `test-audit/`, `robust-workflow-plan/` (not at the top level today; Neon listed them, so find and check them first)
- `qa/legacy-retire-review/` 0.02 MB (PRs 52 to 55)

## C. Exact duplicates (about 588 MB, 142 groups, per Neon)
Mostly the same `.glb`, `.wav` and sheet files copied into several `astra/NN/` projects (the `Journey`, `Nave`, `Control` and `Before23` test copies). Needs a per-group look. Proposal: keep one copy per deliverable's own folder, and delete the `Control/`, `Before23/` and `Reference/` test projects in 23 and 24 once those deliverables are applied. Biggest folders: 14-island-kit 249 MB, 23-region-performance 192 MB, 24-spiral-pacing 160 MB, 20-skill-vfx 155 MB, 26-region-sound 120 MB, 16-monsters 110 MB.

## D. Keep until applied (the waiting room)
`code/` (8 MB, 12 drafts), `design/` (0.2 MB), `qa/` (0.1 MB), and the astra deliverables 10 to 26 minus their caches. Each gets removed after its PR merges. Note: 13-unused-clips and 25-sound-direction are 0 MB, so they are only notes; confirm they are still needed.

## E. Fixes, not deletions
1. `Deliverables/README.md` is stale: it lists 20 deleted paths and misses the current folders. Rewrite it. Add `astra/README.md`.
2. 12 broken relative links in `NOTES.md` files (`08-pike-clip`, `14-island-kit/P1/before`). Fix when item B is removed.
3. `design/lore-class-choice/changes.md`: uses D104 to D106, which clash with `docs/DECISIONS.md` (D104 to D108), and still says Lancer/Swordsman. Renumber from D109 and use Guardian/Duelist before anyone applies it.
4. `code/crystal-flurry` renames Twin Cross (D106) and drops guard-block fast entry (D104). You have settled both; record that in DECISIONS.md in the PR that applies the draft.
5. Draft overlap: `hero.gd` is in 7 drafts, `game.gd` in 5, and there are 3 different `moves.res` files. The stacked order is the only safe order, and every PR after the first should be rebased and re-checked. Do not reorder them.

## Suggested order
A first (frees ~310 MB, zero risk), then B, then C with your approval of the group list, then E1 to E3.
