# Docs Sync — Ready-to-Apply Versions (2026-12-21, `main` `8ccd4b6` + `pending PR 68`)

- **Author:** Neon (Antigravity)
- **Basis:** Synced against `C:\AI PROJECTS 2027\ChibiValley` live `main` at **`8ccd4b6`** (`docs/DECISIONS.md` through **D111** PR #65, **D112** PR #66, **D113** PR #67; `config/tuning.tres`; `config/boss_bell_warden.cfg`; `config/shiori.cfg`; `config/hero_moves/{duelist,guardian}.cfg`; `scripts/actors/{hero,monster,boss_bell_warden}.gd`), plus **`pending PR 68` (`D114`, `claude/pack34-integration` — note: PR #68 merged as `c590516` while this pass was finishing, so `docs/DECISIONS.md` already carries its exact verbatim `D114` row!)**, plus Lior's Dec 20–21 confirmations (`OQ-1..OQ-14`).
- **Renumbering:** Live `main` claimed **`D111–D113`** and **`D114`** is reserved for **`pending PR 68`**, so all 17 proposals from our prior `docs-sync` (`D112–D128`) are shifted `+3` to **`D115–D131`**.
- **Safety:** **No repo files were edited directly.** Ready-to-apply full copies live inside `Deliverables/docs-sync/` mirroring repo paths. No `git` run. All files are UTF-8 (no BOM), LF line endings.

## Files in `Deliverables/docs-sync/`

| Ready-to-apply file | Target repo path |
| --- | --- |
| `docs/DECISIONS.md` | `docs/DECISIONS.md` |
| `docs/Hakuyo-game-design.md` | `docs/Hakuyo-game-design.md` |
| `docs/Hakuyo-project-plan.md` | `docs/Hakuyo-project-plan.md` |
| `README.md` | `README.md` |

---

## Stale Lines List (for One-PR Application)

Every place live **`main` (`8ccd4b6`)** and our **prior `Deliverables/docs-sync/` proposals** disagreed with current code (`D111–D113`) or **`pending PR 68` (`D114`)**. All items below are already fixed in the mirrored files in this folder; items marked **`pending PR 68`** depend on PR #68 merging first (or keeping the tag until it merges).

### A. Stale Lines on Live `main` (`8ccd4b6`)

| File : Line(s) | Stale on live `main` | Current code truth (`8ccd4b6` / **`pending PR 68`**) |
| --- | --- | --- |
| `docs/Hakuyo-game-design.md:3` | Says `"three classes"`, stops at Dec 16 / `D103` | Two classes (Guardian, Duelist; bare fists unclassed start), synced through `D131` |
| `docs/Hakuyo-game-design.md:53, 88` | Red telegraph `"must be dodged"` | **D113:** Guardian's raised Kite Shield stops every boss attack incl. red Bell Slam; red stays dashed and ignores post-hit i-frames (non-blockers dodge with Space) |
| `docs/Hakuyo-game-design.md:89` | `"masked cultists, not animals"` | **D124:** wild shore creatures (Breaker Crab `1B`, no white leaf) inhabit the coast alongside cultists |
| `docs/Hakuyo-game-design.md:98` | Shield `"still a buckler"`, omits Frostleaf / twin scale / trial lock | **D111, D118, D129:** Astra 12 Kite Shield, Frostleaf Twin Blades (`~0.496 m`), free trial bout then permanent lock |
| `docs/Hakuyo-game-design.md:118–119, 133, 145` | Missing Dusk Coast (`3.4 m/s` OOC / `2.1 m/s` combat), Quickening, 3rd warp lantern beacon, Easy/Hard Tide Cave, `2.40 m` Boss 1, `45% HP` awakening | **D117, D119, D121–D124, D126, D130–D131** |
| `docs/Hakuyo-game-design.md:160–165` | Controls omit Guardian `R` Roar, `Shift` Quickening, `M` map, Space skill-cancel, Guardian blocking red slams | **D113, D120–D122**; **pending PR 68 (`D114`)** Passing Cut 2 hits |
| `docs/Hakuyo-game-design.md:175–179` | Omits two-class clarification, free trial bout + lock, Quickening, weapon awakening, Frostleaf blades | **D111, D115–D118, D122, D129–D130** |
| `docs/Hakuyo-game-design.md:194` | Omits `0.8 s` combo resume window after a swing ends | **D113:** `combo_resume_window = 0.8 s` for Guardian & Duelist (`tuning.tres:26`, `hero.gd:1296–1299`) |
| `docs/Hakuyo-game-design.md:203–208` | Says `"buckler"`, `"a blocked hit readies the fast Shieldquake"`, and `"red ground slam cannot be blocked"` | **D109, D113:** Kite Shield; blocking does NOT ready fast Q; Guardian's block stops **every** boss attack incl. red Bell Slam (`boss_bell_warden.cfg:127`, `hero.gd:1682–1696`) |
| `docs/Hakuyo-game-design.md:219–222` | Guardian Step Back `1.5 s`, Duelist Dash `2.25 s`, omits Space cancelling skills | **D113:** Step Back **`4.0 s`** (`0.48 s` duration, `1.42 m`), Duelist Dash **`4.5 s`** (2 charges), **Space cancels any skill in progress** (`Q`, `E`, `R`, Roar) (`hero.gd:67, 418–420`) |
| `docs/Hakuyo-game-design.md:229` | MP `"+1 per landed hit"` | `+1` per basic attack swing (not per monster or multi-hit skill tick) |
| `docs/Hakuyo-game-design.md:247` | `"Bosses take a 0.3 s stagger instead of a stun"` | **D113:** **nothing the player does staggers a boss** (`boss_bell_warden.cfg:27`); half-strength slow (`0.5`) stands |
| `docs/Hakuyo-game-design.md:255` | Fast-Q window `"0.35 s"`, omits R combo-CD bonus, Space cancel, Quickening | **D113:** fast-Q window = **`0.8 s`** (`tuning.tres:25`); R skills (`Blade Spiral`, `Guardian's Roar`) get **`4 s` CD** (vs `8 s`) in that same `0.8 s` window; Space cancels any skill; Quickening `Shift` (`D122`) |
| `docs/Hakuyo-game-design.md:257–265` | Guardian `R` missing; Blade Spiral `3 s` / `1.55 m` / 1 turn; Passing Cut single `24` hit; `:265` omits Space skill-cancel | **D112, D113:** Guardian `R` Roar (`8 s / 4 s` CD, `1.0 s` slow wind-up / shout `0.5 s` `F30`, plain taunt, turns enemies); Blade Spiral (`1.86 m`, **2 turns**, 2 hits, `8 s / 4 s` CD); Space cancels any skill. ***Pending PR 68 (`D114`)***: Passing Cut 2 hits (`10 + 14`, `F5` & `F13`, push/stagger on 2nd hit, fast Q armed), Blade Spiral push moved to 2nd turn, Roar skips enemies already winding up |
| `docs/Hakuyo-game-design.md:267` | Skills unlock marked `"Open"` | Settled (`OQ-1`/`OQ-8`, `D120`/`D122`): full kit + Roar + Quickening at Quest 2 |
| `docs/Hakuyo-game-design.md:275, 284` | Cultist wind-up `0.7 s`, omits crowd spacing/ringing, `:284` says `Aggro Call` | **D113, D120:** cultist wind-up **`0.8 s`** (`tuning.tres:69`), monsters push apart (`0.3 m` gap) & ring the hero (`monster.gd:91–94`), `Guardian's Roar` |
| `docs/Hakuyo-game-design.md:294, 449` | `"no difficulty setting"` | **D123, D131:** open world has no difficulty setting; **Tide Cave** has Easy / Hard (Dungeons 2–3 decided after playtest) |
| `docs/Hakuyo-game-design.md:298–308` | Boss slam `3.5 m` / unblockable, swipe `0.8 s`, slam `1.2 s`, omits `2.40 m` / `16 × 16 m` / `45% HP` awakening / repeat-clear rule | **D113, D117, D119, D123, D126, D128:** Bell Warden `2.40 m`, `16 × 16 m` arena, `4.42 m` red slam (blockable by Guardian, pierces post-hit i-frames), all 5 wind-ups `+0.1 s` (`0.90 / 0.95 / 1.00 / 1.30 / 1.05 s`), no boss stagger, `45% HP` Tier 2 awakening, repeat clears pay kill EXP + boss coins (`120 / 180` every clear) |
| `docs/Hakuyo-game-design.md:316` | Shiori untouchable (matches `D112`), but omits follow-fix & Astra 33 FX | **D112:** calm `2.0–3.0 m` follow behind hero, never backs away, slides along walls, Astra 33 heal leaves & off-screen speech line |
| `docs/Hakuyo-game-design.md:369–371` | Anti-grind omits repeat dungeon clear rule & half-up rounding | **D123, D125, D126:** repeat clears = kill EXP + boss coins only; 5% death loss rounds half-up (L1 `40`, L4 `66`, L9 `151`) |
| `docs/Hakuyo-game-design.md:381, 402, 416` | Items/shop/Kintsugi omit `OQ-12` hybrid shop & Duelist offhand charm | **D130:** T2 awakening at Boss 1, Haru sells T3 reforging (`600–1,000` coins), Duelist buyable offhand charm, Kintsugi mends carry forward (`1 → 2 → 3`) |
| `docs/Hakuyo-game-design.md:437` | `"No full map screen in chapter 1 (D71)"` | **D121:** top-right compass + painted Region 1 island map on `M` |
| `docs/Hakuyo-game-design.md:508, 510, 512, 513` | Four unchecked open questions already decided | Settled by `D110`/`D120`/`D122` (Roar/Quickening/Burn), `D129` (trial + lock), `D130` (hybrid shop + Duelist charm) |
| `docs/Hakuyo-project-plan.md:3, 25–28, 53, 56, 63–64, 134, 169–173` | `"three classes"`, `"Twin Cross"`, `"Crossing and --legacy"`, `0.7 s` monster wind-up, unblockable slam, omits `D107–D113`, `D114 (pending PR 68)`, `D115–D131`, and 3 settled open questions | Updated in full in `Deliverables/docs-sync/docs/Hakuyo-project-plan.md` |
| `README.md:52–53, 63, 75, 81` | Guardian row omits `R` Roar & blocking red slam; both rows omit `0.8 s` combo resume, `8 s / 4 s` R CD, Blade Spiral `1.86 m` / 2 turns, and **`pending PR 68`** Passing Cut 2 hits / Spiral push / Roar wind-up skip; `:63` says `"all three classes"` | Updated in `Deliverables/docs-sync/README.md` (preserving live `README.md`'s `--shiori-check`, `N`, `4 s` Step Back, `4.5 s` Dash, `0.8 s` fast-Q, Space skill-cancel) |
| `README.md:101` | Monster prose still says **`winds up for 0.7 s`** (contradicting `README.md:229` & `tuning.tres:69` `0.8 s`!) and omits monster spacing/ringing | **D113:** `0.8 s` wind-up + monsters push apart & ring the hero |
| `README.md:155, 267, 318` | Buckler wording omits Astra 12 Kite Shield & Astra 31 Frostleaf (`D111`); `:318` omits `--boss-check` and `--shiori-check` | Updated in `Deliverables/docs-sync/README.md` |
| `config/hero_moves/guardian.cfg:219` *(code/config comment only — not mirrored here)* | Stale comment `; Guardian R: Guardian's Roar (Astra draft 11 — 0.550 s, shout & taunt on F13 = 0.2167 s).` | Keys run to `1.0 s` and `hero.gd:799–801` fires plant at `F17` and shout at `F30 = 0.50 s` (**D113**); Claude session can fix this 1-line comment separately if desired |

### B. Stale Lines in Prior `Deliverables/docs-sync/` Proposals (Now Fixed Here)

| Prior `Deliverables/docs-sync/` File : Line(s) | What was stale in our prior proposal | Fix applied now |
| --- | --- | --- |
| `docs/DECISIONS.md:26` | `D111` was a `*(Reserved for PR #65)*` placeholder; `D112`–`D113` from `main` and `D114` (`pending PR 68`) were missing; our proposals started at `D112` | Pasted live `D111–D113` verbatim from `main`, added `D114` (`pending PR 68`), shifted all 17 proposals `+3` to **`D115–D131`** |
| `docs/DECISIONS.md:31, 32, 35` (old `D116, D117, D120`) | Claimed red Bell Slam is unblockable, Shiori has Spirit Tether (`= hero.max_hp`) & `12 s` Reform, Roar is `10 s` CD | Updated in `D119, D120, D123` to align with `D112` (untouchable Shiori), `D113` (Guardian blocks red slam, `+0.1 s` wind-ups, no boss stagger, Roar `8 s / 4 s` & `0.5 s` shout), and **`pending PR 68` (`D114`)** |
| `docs/Hakuyo-game-design.md:119, 320` & `docs/Hakuyo-project-plan.md:63` | Still described Shiori as **targetable with Spirit Tether bar & `12 s` Reform** | Replaced with **`D112` untouchable Shiori** (no Spirit bar/Reform, calm `2–3 m` follow-fix, Astra 33 heal leaves & off-screen speech) |
| `docs/Hakuyo-game-design.md:210, 224, 302` & `docs/Hakuyo-project-plan.md:56` | Still described red Bell Slam as **unblockable** (`goes through a raised shield`) | Updated to **`D113`**: Guardian's raised shield stops every boss attack incl. red Bell Slam; stays red/dashed & pierces post-hit i-frames |
| `docs/Hakuyo-game-design.md:221–222` & `README.md:51–52` | Still had Step Back `1.5 s` and Duelist Dash `2.25 s`; omitted Space cancelling skills | Updated to **`D113`**: Step Back **`4.0 s`**, Duelist Dash **`4.5 s`**, Space cancels any skill (`Q`, `E`, `R`, Roar) |
| `docs/Hakuyo-game-design.md:196, 257, 263, 265–266, 269` | Still had `0.35 s` fast-Q window, no `0.8 s` combo resume, Roar `10 s` / `F13`, Blade Spiral `1.55 m` / 1 turn / `3 s`, Passing Cut 1 hit | Updated to **`D113`** (`0.8 s` fast-Q & combo resume, Roar `8 s / 4 s` & `0.5 s` shout, Blade Spiral `1.86 m` / 2 turns / `8 s / 4 s` CD, Space cancel) + **`pending PR 68` (`D114`)** tags |
| `docs/Hakuyo-game-design.md:249, 279, 302` & `docs/Hakuyo-project-plan.md:26` & `README.md:101, 228` | Still had `0.3 s` boss stagger and old wind-ups (`0.7 s` cultist, `0.8 s` boss swipe, `1.2 s` slam) | Updated to **`D113`**: zero boss stagger, all monster/boss wind-ups `+0.1 s` (`0.8 s` cultist; `0.90 / 0.95 / 1.00 / 1.30 / 1.05 s` Boss 1), monster spacing/ringing |
| `docs/Hakuyo-game-design.md:385, 406, 420, 453, 514, 516–517` & `docs/Hakuyo-project-plan.md:171, 173` | Confirmed `OQ-5, 7, 10, 11, 12, 14` were only in `DECISIONS.md`, not yet applied to design doc body or Open Questions | Propagated **`D126–D131`** into World, Classes, Bosses, Items/Economy, Settings, and checked off settled Open Questions |
| `README.md:34–35, 76, 80–82, 107–118` | Missing live `main` additions from PR #64/#67: `--shiori-check`, `N` key, `Space cancels any skill`, and `Skill (Q, E, R, Roar)` row in "What cancels what" | Re-synced against live `main` `README.md` so nothing on `main` is regressed |

---

## Renumbering Map (`D112–D128` → `D115–D131`)

Live `main` holds **`D104–D113`** verbatim; **`D114`** is reserved for **`pending PR 68`** (`claude/pack34-integration`). All 17 proposals shifted `+3`:

| Prior ID | New ID | Summary |
| --- | --- | --- |
| *(live `main`)* | **`D111`** | Duelist Astra 30 poses + Astra 31 Frostleaf blade (merged PR #65) |
| *(live `main`)* | **`D112`** | Shiori untouchable, follow-fix, Astra 33 heal leaves & off-screen line (merged PR #66) |
| *(live `main`)* | **`D113`** | Combat tuning pass: `0.8 s` fast-Q & combo resume, Space cancels skills, Step Back `4 s`, Dash `4.5 s`, monster spacing, Roar `0.5 s` shout / `8 s / 4 s` CD, Blade Spiral `1.86 m` 2 turns `8 s / 4 s` CD, Guardian blocks red Bell Slam, zero boss stagger, `+0.1 s` wind-ups (merged PR #67) |
| *(reserved)* | **`D114`** | **`pending PR 68`**: pack 34 animations, Passing Cut 2 hits (`10 + 14`, `F5` & `F13`, push/stagger on 2nd hit, fast Q armed), Blade Spiral push on 2nd turn, Roar skips winding-up enemies |
| `D112` | **`D115`** | Two classes only (Guardian & Duelist; bare fists/*Wanderer* is unclassed start) |
| `D113` | **`D116`** | Broken-world start & Quest 2 class choice |
| `D114` | **`D117`** | Long Tide Cave & story-driven weapon awakening at `45% HP` |
| `D115` | **`D118`** | Duelist twin blades art scale (`~0.496 m`) |
| `D116` | **`D119`** | Boss 1 (Bell Warden) & `16 × 16 m` boss arena (notes `D113` overrides) |
| `D117` | **`D120`** | Shiori healing, Tide Cave R3–R5 Burn (`OQ-9`), Tier A+ stats & Guardian's Roar (`OQ-1`; aligns with `D112`/`D113` + `pending PR 68`) |
| `D118` | **`D121`** | Region 1: The Dusk Coast (`~300 × 220 m`, `3.4 m/s` OOC, `M` map, 3rd warp lantern beacon, `OQ-3/4/6`) |
| `D119` | **`D122`** | Quickening (`Shift`, unlocks Q2, resets on dungeon entry & shrine respawn, `OQ-8`) |
| `D120` | **`D123`** | Dungeon Easy / Hard & repeat-clear reward rule |
| `D121` | **`D124`** | Astra 16 Region 1 monster roster (Breaker Crab wild animal, `OQ-13`) |
| `D122` | **`D125`** | 5% death EXP loss rounds half-up (L1 `40`, L4 `66`, L9 `151`) |
| `D123` | **`D126`** | Repeat Hard clears keep `180` boss coins (`OQ-5`) |
| `D124` | **`D127`** | Areas 2 & 3 NPCs later (1/area); Haru & Shiori bridge (`OQ-7`) |
| `D125` | **`D128`** | Bell Warden PR #61/#63 numbers kept as shipped (`OQ-10`, plus `D113`) |
| `D126` | **`D129`** | Free trial bout of both kits at Quest 2, then permanent class lock (`OQ-11`) |
| `D127` | **`D130`** | Hybrid weapon shop, T2 Boss 1 awakening, Haru T3 reforging (`600–1,000` coins), Duelist offhand charm, Kintsugi carry-forward `1→2→3` (`OQ-12`) |
| `D128` | **`D131`** | Easy / Hard for Tide Cave only for now (`OQ-14`) |

---

## How to Apply (for Claude Code Session — One PR)

1. Wait for **PR #68 (`D114`)** to merge into `main` (or, if applying before PR #68 merges, keep the **`pending PR 68`** tags intact and paste `D114`'s final wording after PR #68 merges).
2. Create a docs branch/worktree (`tools\new_task.ps1 -Agent claude -Task docs-sync`) from fresh `origin/main`.
3. Copy the 4 mirrored files (`docs/DECISIONS.md`, `docs/Hakuyo-game-design.md`, `docs/Hakuyo-project-plan.md`, `README.md`) into the worktree root.
4. In `docs/DECISIONS.md`, replace the `D114` placeholder row with the exact verbatim `D114` row from merged PR #68, and strip the `pending PR 68` parenthetical markers once PR #68 is on `main`.
5. Run `git diff` to confirm no unintended changes on `main` were overwritten, run `tools/quick_check.ps1` if required, push, and open a PR for review.

---

## Outside-Scope Files Note (Not Touched Here)

Per scope ("Work in `Deliverables/docs-sync/` and add a short entry in `AGENT_NOTES.md`"), the following files outside `Deliverables/docs-sync/` still reference the pre-shift `D112–D128` numbers and were **not** edited in this pass:
- `Deliverables/design/ch1-quests/{design,questions}.md`
- `Deliverables/design/lore-class-choice/changes.md`
- `Deliverables/design/shiori-follower/followups.md`
- `Deliverables/code/dungeon-difficulty/{NOTES.md,files/scripts/world/dungeon_gate_npc.gd}`
- `docs/PERF_BUDGET.md:34, 47, 88` (still mentions `"recolours of one mesh"`, `Aggro Call`, and `buckler`)
- `config/hero_moves/guardian.cfg:219` (stale comment still says `0.550 s, F13` for `knight_roar`)
