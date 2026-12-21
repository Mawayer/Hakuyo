# Proposal Renumber Log (`D112–D128` → `D115–D131`, `+3` Shift)

- **Date:** 2026-12-21
- **Author:** Neon (Antigravity)
- **Mapping source:** [`Deliverables/docs-sync/NOTES.md`](NOTES.md)
- **Rule:** Old proposal IDs `D112–D128` shifted `+3` to `D115–D131` in a single pass. Live `main` decisions **`D110–D114`** (PR #64–#68) were checked by subject and left intact; zero files in these 4 targets previously contained live `D112–D114` references.
- **Total updated:** **6 files**, **72 changed lines**, **90 decision tokens shifted** (plus 1 sequence-note clarification on `Deliverables/design/lore-class-choice/changes.md:265` listing live `D112–D114`).
- **Scope note:** No `git` run, no repo files edited, and no executable code changed (only the doc comment on `dungeon_gate_npc.gd:148`). All files remain UTF-8 without BOM, LF line endings.

## Summary by File

| File | Changed lines | Tokens shifted | Live IDs kept |
| --- | ---: | ---: | --- |
| `Deliverables/design/ch1-quests/design.md` | 23 | 27 | — |
| `Deliverables/design/ch1-quests/questions.md` | 14 | 17 | — |
| `Deliverables/design/lore-class-choice/changes.md` | 30 | 40 | `D110`, `D111` (and added live `D112–D114` note on L265) |
| `Deliverables/design/shiori-follower/followups.md` | 3 | 4 | `D109` |
| `Deliverables/code/dungeon-difficulty/NOTES.md` | 1 | 1 | — |
| `Deliverables/code/dungeon-difficulty/files/scripts/world/dungeon_gate_npc.gd` | 1 | 1 | — |
| **Total** | **72** | **90** | — |

### Zero-Hit Files Under `Deliverables/code/dungeon-difficulty/` (10 files, untouched)
- `files/config/region_1_overland.cfg`
- `files/config/tide_cave_difficulty.tres`
- `files/scripts/actors/boss_bell_warden.gd`
- `files/scripts/core/dungeon_difficulty.gd`
- `files/scripts/core/game.gd`
- `files/scripts/core/player_progress.gd`
- `files/scripts/core/tide_cave_config.gd`
- `files/scripts/world/overland_world.gd`
- `files/tools/difficulty_check.gd`
- `files/tools/run_autotest.ps1`

---

## 1. `Deliverables/design/ch1-quests/design.md` (23 lines, 27 tokens)

| Line | Old → New | Subject verified |
| ---: | --- | --- |
| `L15` | `D119` → `D122` | Quickening (`Shift`) unlocks at Quest 2 and resets on dungeon entry & shrine respawn (`OQ-8`) |
| `L17` | `D120` → `D123` | Tide Cave Easy / Hard & repeat clears pay kill EXP + boss coins only |
| `L41` | `D121` → `D124` | Breaker Crab plain wild shore animal, no white leaf (`OQ-13`) |
| `L48` | `D125` → `D128` | Bell Warden PR #61/#63 shipped numbers confirmed (`OQ-10`) |
| `L92` | `D126` → `D129` | Free trial bout of both kits & permanent class lock (`OQ-11`) |
| `L98` | `D127` → `D130` | Hybrid shop, T3 reforging `600–1,000` coins, Duelist charm, Kintsugi carry-forward (`OQ-12`) |
| `L164` | `D120` → `D123` | Repeat clears (Easy & Hard) pay kill EXP × diff mult + boss coins only |
| `L165` | `D123` → `D126` | Repeat Hard clears keep paying `180` boss coins every time (`OQ-5`) |
| `L257` | `D124` → `D127`, `D128` → `D131` | Areas 2–3 NPCs later / Haru & Shiori bridge (`OQ-7`); Easy/Hard Tide Cave only (`OQ-14`) |
| `L323` | `D113` → `D116`, `D117` → `D120` | `OQ-1` Quest 2 class choice & Guardian's Roar (`R`) unlock |
| `L324` | `D113` → `D116` | `OQ-2` Quest 2 short cultist wave in Pine Shore Shrine courtyard |
| `L325` | `D118` → `D121` | `OQ-3` Sachi, Ren, Yuzu & Issei give Area 1 side quests |
| `L326` | `D118` → `D121` | `OQ-4` Dusk Coast island plan trimmed EXP numbers |
| `L327` | `D120` → `D123`, `D123` → `D126` | `OQ-5` Repeat dungeon clear rule & `180` Hard boss coins |
| `L328` | `D118` → `D121` | `OQ-6` `Pine Cape` reward on optional Headland Warden `S8` |
| `L329` | `D124` → `D127` | `OQ-7` One new NPC per area for Areas 2–3 later; Haru & Shiori bridge |
| `L330` | `D119` → `D122` | `OQ-8` Quickening final name & reset rules |
| `L331` | `D117` → `D120` | `OQ-9` All Tide Cave R3–R5 Casters apply Burn |
| `L332` | `D116` → `D119`, `D125` → `D128` | `OQ-10` Bell Warden PR #61/#63 shipped numbers & `16 × 16 m` arena |
| `L333` | `D126` → `D129` | `OQ-11` Free trial bout of both kits, then permanent class lock |
| `L334` | `D127` → `D130` | `OQ-12` Hybrid shop, Duelist offhand charm & Kintsugi carry-forward |
| `L335` | `D121` → `D124` | `OQ-13` Breaker Crab plain wild animal, no white leaf |
| `L336` | `D128` → `D131` | `OQ-14` Easy / Hard for Tide Cave only for now |

## 2. `Deliverables/design/ch1-quests/questions.md` (14 lines, 17 tokens)

| Line | Old → New | Subject verified |
| ---: | --- | --- |
| `L5` | `D113` → `D116`, `D117` → `D120` | `OQ-1` Guardian's Roar (`R`) unlock at Quest 2 |
| `L6` | `D113` → `D116` | `OQ-2` Pine Shore Shrine courtyard cultist wave |
| `L7` | `D118` → `D121` | `OQ-3` Side-quest givers (Sachi, Ren, Yuzu, Issei) |
| `L8` | `D118` → `D121` | `OQ-4` Trimmed Area 1 EXP numbers |
| `L9` | `D120` → `D123`, `D123` → `D126` | `OQ-5` Repeat dungeon EXP & `180` Hard boss coins |
| `L10` | `D118` → `D121` | `OQ-6` `Pine Cape` on Headland Warden (`S8`) |
| `L11` | `D124` → `D127` | `OQ-7` Areas 2–3 NPCs later; Haru & Shiori bridge |
| `L12` | `D119` → `D122` | `OQ-8` Quickening final name & reset rules |
| `L13` | `D117` → `D120` | `OQ-9` Burn on all Tide Cave R3–R5 Casters |
| `L14` | `D116` → `D119`, `D125` → `D128` | `OQ-10` Bell Warden PR #61/#63 shipped numbers |
| `L15` | `D126` → `D129` | `OQ-11` Free trial bout, then permanent class lock |
| `L16` | `D127` → `D130` | `OQ-12` Hybrid shop, Duelist charm & Kintsugi carry-forward |
| `L17` | `D121` → `D124` | `OQ-13` Breaker Crab plain wild animal |
| `L18` | `D128` → `D131` | `OQ-14` Easy / Hard for Tide Cave only for now |

## 3. `Deliverables/design/lore-class-choice/changes.md` (30 lines, 40 tokens)

| Line | Old → New | Subject verified |
| ---: | --- | --- |
| `L6` | `D112` → `D115` | Two classes only (Guardian & Duelist) |
| `L7` | `D116` → `D119` | Bell Warden `2.40 m` at end of Tide Cave |
| `L8` | `D114` → `D117` | Story-driven weapon awakening at `45% HP` |
| `L9` | `D115` → `D118` | Duelist twin blades art scale (`~0.496 m`) |
| `L181` | `D114` → `D117`, `D116` → `D119` | Weapon awakening & Bell Warden `2.40 m` / `16 × 16 m` arena |
| `L265` | `D113` → `D116`, `D115` → `D118`, `D112` → `D115` | Superseding-rows sequence note (`D110`, `D111` kept; **clarified** to also list live `D112` [untouchable Shiori, PR #66], `D113` [combat tuning pass, PR #67], `D114` [Astra 34, PR #68] before `D115`) |
| `L271` | `D113` → `D116` | `D15` review under broken-world / Quest 2 class choice |
| `L272` | `D113` → `D116` | `D25` replaced in part by Quest 2 class choice (`D116+`) |
| `L273` | `D113` → `D116` | `D33` updated by Quest 2 class choice |
| `L274` | `D113` → `D116` | `D46` updated by Quest 2 class choice (`D116+`) |
| `L275` | `D113` → `D116` | `D61` replaced by Quest 2 class choice (`D116+`) |
| `L276` | `D113` → `D116` | `D64` replaced by Quest 2 class choice (`D116+`) |
| `L277` | `D114` → `D117` | `D66` replaced in part by Boss 1 weapon awakening |
| `L278` | `D113` → `D116` | `D82` replaced by Quest 2 class choice |
| `L279` | `D113` → `D116` | `D83` replaced by Quest 2 class choice (`D116+`) |
| `L280` | `D113` → `D116` | `D87` review under Quest 2 class choice |
| `L281` | `D113` → `D116` | `D90` review under Quest 2 class choice |
| `L282` | `D113` → `D116` | `D91` updated by Quest 2 class choice |
| `L283` | `D113` → `D116` | `D100` updated by Quest 2 class choice |
| `L285` | `D113` → `D116` | `D103` note under Quest 2 class choice |
| `L287` | `D112` → `D115` | Section 2.2 heading: append after two-classes decision (`D115`) |
| `L290` | `D113` → `D116`, `D115` → `D118` | Section heading: `D116 to D118` class choice & awakening weapons |
| `L294` | `D113` → `D116`, `D112` → `D115` | Table row: Quest 2 class choice; cites two classes only (`D115`) |
| `L295` | `D114` → `D117`, `D116` → `D119` | Table row: weapon awakening; cites Bell Warden `2.40 m` (`D119`) |
| `L296` | `D115` → `D118` | Table row: Duelist twin blades art scale |
| `L312` | `D113` → `D116`, `D115` → `D118` | Historical Dec 13 note referencing `D116–D118` |
| `L354` | `D115` → `D118` | Art note: Duelist two shorter swords |
| `L371` | `D113` → `D116`, `D115` → `D118` | Campaign gear overview (`D116–D118`) |
| `L387` | `D113` → `D116` | Campaign class choice (Guardian-only shield) |
| `L406` | `D113` → `D116`, `D115` → `D118`, `D114` → `D117` | Guardian pike, Duelist twin blades scale, Tide Cave weapon awakening |

## 4. `Deliverables/design/shiori-follower/followups.md` (3 lines, 4 tokens)

| Line | Old → New | Subject verified |
| ---: | --- | --- |
| `L86` | `D119` → `D122` | Quickening (`Shift`) impact on `simulate_run()` (`D109` kept) |
| `L98` | `D119` → `D122` | Quickening (`Shift`) note in `tools/shiori_check.gd` (`D109` kept) |
| `L107` | `D119` → `D122`, `D120` → `D123` | Quickening & Dungeon Easy/Hard priority item |

## 5. `Deliverables/code/dungeon-difficulty/NOTES.md` (1 line, 1 token)

| Line | Old → New | Subject verified |
| ---: | --- | --- |
| `L92` | `D120` → `D123` | Repeat clears pay kill EXP only heading |

## 6. `Deliverables/code/dungeon-difficulty/files/scripts/world/dungeon_gate_npc.gd` (1 line, 1 token — doc comment only)

| Line | Old → New | Subject verified |
| ---: | --- | --- |
| `L148` | `D120` → `D123` | Doc comment: repeat clears pass `run_kill_exp` only |
