# Block Gauge Specification (Task 6 — Project Plan Row 5)

Buildable specification for the gauge-only block system (`docs/Hakuyo-game-design.md` "Block" & "Resources"), layered onto the **`HEAD 104a2b3`** shield-disc hit test (`Decided (04_decisions D1)`). Zero perfect-block, slow-motion, or auto-counter behaviour exists anywhere in this spec.

- **Move-speed independence:** `Decided (04_decisions D1)` keeps standing-still blocking (`block_move_speed_mult = 0.0`, `block_knockback = 0.0` at `HEAD 104a2b3`); drain, refill, and the empty-gauge rule are intentionally decoupled from block move speed so tuning it later never breaks gauge behaviour.

---

## 1. Data & Tuning Fields (Cross-Checked with `Deliverables/data_schema.md`)

| Field | File | Value | Source |
| --- | --- | --- | --- |
| `hero_combat.block_gauge_hp_mult` | `data/levels.json` | `2.0` (`max_gauge = 2 × max_hp`) | Design doc |
| `hero_combat.block_drain_raw_mult` | `data/levels.json` | `1.0` (100% of raw hit damage before chip) | `Proposal (Q4)` |
| `hero_combat.block_chip_mult` | `data/levels.json` | `0.20` (20% HP chip on blocked hit) | Design doc (placed per Claude §3c) |
| `block_gauge_refill_delay_s` | `config/tuning.tres` | `1.0` s after last blocked hit | Design doc (feel per Claude §3c) |
| `block_gauge_refill_interval_s` | `config/tuning.tres` | `2.0` s between refill ticks | Design doc (feel per Claude §3c) |
| `block_gauge_refill_pct` | `config/tuning.tres` | `0.15` (15% of `max_gauge` per tick) | Design doc (feel per Claude §3c) |
| `block_arc_deg` / `block_move_speed_mult` / `block_knockback` | `config/tuning.tres` | `150°` (placeholder fallback) / `0.0` (`104a2b3`) / `0.0` (`104a2b3`) | `Decided (04_decisions D1)` |

---

## 2. State Machine & Rules

Gauge state runs alongside `Hero.State` (tracked by `block_gauge: float`, `block_gauge_max: float`, `_block_refill_wait: float`, `_block_refill_tick: float`, `last_block_time: float` for Phase 3 Shield Counter's `1.5 s` window):

```
[READY (gauge > 0)] --(block_held)--> [RAISE -> HOLD (Hero.State.BLOCK)]
        ^                                      |
        |                       (violet hit touches shield_disc)
        |                                      v
        |                             [BLOCKED_HIT]
        |                          drain = raw * 1.0
        |                          chip  = raw * 0.20
        |                          reset refill delay = 1.0 s
        |                             /            \
        |                  (gauge > 0)              (gauge <= 0)
        |                       |                        |
        |                  stay HOLD                [EMPTY]
        |                                  gauge = 0, exit to State.MOVE
        |                                  (NO stun, NO hurt state)
        |                                  cannot re-enter BLOCK while gauge == 0
        |                                                |
        +-----(after 1.0 s delay + 2.0 s tick = 3.0 s: +15% max_gauge; usable at 15% [Q1])-----+
```

### Exact Rules
1. **Can raise block?** Allowed when `block_gauge > 0.0` (from `State.MOVE` or `State.ATTACK` after `chain` time, matching `HEAD 104a2b3`). An empty gauge can block again as soon as the first `+15%` refill tick lands (`Decided (Lior, Dec 13, 07_wave2_review Q1)`); it does not need to be full.
   - **Held button after empty (`Proposal`):** Because `block_held` is level-sensitive (matching current `_try_block`), **keeping RMB held after emptying automatically raises block again on the tick the first `+15%` refill arrives (`3.0 s`)** without requiring a release and re-press.
   - **Empty-gauge feedback edge trigger (`Proposal`):** Track `_prev_block_held: bool`; fire the brief HUD bar shake/flash **only on the press rising edge** (`block_held and not _prev_block_held`) while `block_gauge <= 0.0`, never repeatedly on every held physics tick.
2. **Shield-disc integration (`monster.gd:_sweep_hand` + `hero.gd:receive_hit`):**
   - `HitInfo` gains `var is_blockable := true` (`true` for violet melee swipes and caster bolts; `false` for red boss ground-slam shockwaves).
   - A hit is **blocked** iff `state == State.BLOCK` **and** `block_gauge > 0.0` **and** `hit.is_blockable` **and** `hit.on_shield` (or frontal `block_arc_deg` fallback on placeholder models without a buckler).
   - If a hit misses the shield disc (flank `100°`, back `180°`) or `hit.is_blockable == false` (red attack), it **bypasses the block gauge completely**, deals full `hit.damage`, triggers `State.HURT`, and does **not** drain gauge or reset the refill timer.
3. **Blocked hit resolution:**
   - **Drain:** `block_gauge = maxf(block_gauge - hit.damage * block_drain_raw_mult, 0.0)`.
   - **Chip HP damage:** `_apply_damage(hit.damage * block_chip_mult)` (if HP reaches `0`, hero dies via `_die()`).
   - **Refill timer reset:** `_block_refill_wait = block_gauge_refill_delay_s` (`1.0 s`), `_block_refill_tick = 0.0`.
   - **Shield Counter window (Phase 3 hook):** record `last_block_time = 0.0` (counts up; `<= 1.5 s` enables `skill_shield_counter`).
   - **Empty transition:** If `block_gauge <= 0.0`, exit `State.BLOCK` cleanly to `State.MOVE` (**no stun**, **no hurt i-frames**), emit `block_gauge_emptied`, play shield-drop recoil/SFX. The blocking hit itself **was** still blocked (took chip, not full hit).
4. **Refill cadence (`Decided (Lior, Dec 13, 07_wave2_review Q1)`):** Runs in `Hero._physics_process` whenever `block_gauge < block_gauge_max` (including while holding block if no hit has landed recently, or while moving/attacking):
   - First count down `_block_refill_wait` (`1.0 s`) to `0.0`.
   - Then accumulate `_block_refill_tick += delta`; each time `_block_refill_tick >= 2.0 s`, subtract `2.0 s` and add:
     `tick_amount = block_gauge_max * 0.15 * (1.0 + 0.10 * n)`
     where `n` is the number of equipped Kintsugi `affix_block_refill` affixes (`block_refill_mult: 0.10`, `Decided (04_decisions D6)` — multiplicative on the 15% tick, e.g., `n = 1` gives `16.5%` of `block_gauge_max`, not `25%`), clamped to `block_gauge_max`, and emit `block_gauge_changed`.
   - The first `+15%` refill tick arrives **`3.0 s`** after the last blocked hit (`1.0 s` delay + `2.0 s` interval), at which point the gauge is `15%` and blocking is usable again (`Decided (Lior, Dec 13, 07_wave2_review Q1)`).
5. **Max HP changes (level up, gear equip/unequip, Kintsugi affix):**
   - Recompute `new_max = max_hp * block_gauge_hp_mult`.
   - **`Proposal`:** Preserve the current fill ratio (`block_gauge = clampf(old_ratio * new_max, 0.0, new_max)`), unless `block_gauge == 0.0` (stays `0.0` so swapping gear cannot cheat an empty gauge).
   - **`Proposal`:** On shrine respawn / fresh spawn, reset to `block_gauge = block_gauge_max`.
   - **Shield gear (`Decided (04_decisions D5)`):** Because shields add `+1 / +3 / +5 max HP`, equipping a Tier 1/2/3 shield automatically raises `block_gauge_max` by `+2 / +6 / +10`.

---

## 3. Worked Examples (Level 1: `max_hp = 50`, `block_gauge_max = 100`)

Refill per 2 s tick = `15` gauge (`n = 0` Kintsugi affixes). Time from `0` to usable (`15` gauge, `15%`) = `1 s delay + 2 s = 3.0 s` (`Decided (Lior, Dec 13, 07_wave2_review Q1)`). Time from `0` to full (`100` gauge) = `1 s delay + 7 ticks × 2 s = 15.0 s` (`15, 30, 45, 60, 75, 90, 100`).

| Scenario | Raw Hit Dmg | Drain / Hit | Chip HP / Hit (`20%`) | Hits Until Gauge Empty | Total Chip HP Across Full Gauge | Time to First Refill (Usable) | Time to Full Refill (100) |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |
| **L1 Hero (100 gauge) vs. Tier A Swipe (min)** | `3` | `3` | `0.6` | **34 hits** (`33×3=99`, 34th empties) | `20.4` HP (`41%` of 50 HP) | `3.0 s` (`15` gauge) | `15.0 s` |
| **L1 Hero (100 gauge) vs. Tier A Swipe (mid)** | `4` | `4` | `0.8` | **25 hits** (`25×4=100`) | `20.0` HP (`40%` of 50 HP) | `3.0 s` | `15.0 s` |
| **L1 Hero (100 gauge) vs. Tier A Swipe (max)** | `5` | `5` | `1.0` | **20 hits** (`20×5=100`) | `20.0` HP (`40%` of 50 HP) | `3.0 s` | `15.0 s` |
| **L1 Hero (100 gauge) vs. Boss 1 Swipe (min)** | `8` | `8` | `1.6` | **13 hits** (`12×8=96`, 13th empties) | `20.8` HP (`42%` of 50 HP) | `3.0 s` | `15.0 s` |
| **L1 Hero (100 gauge) vs. Boss 1 Swipe (max)** | `12` | `12` | `2.4` | **9 hits** (`8×12=96`, 9th empties) | `21.6` HP (`43%` of 50 HP) | `3.0 s` | `15.0 s` |
| *(Context: Rec L4 Hero, 74 HP → 148 gauge, vs. Boss 1 Swipe 8–12)* | `8–12` | `8–12` | `1.6–2.4` | **13–19 hits** | `~29.6` HP (`40%` of 74 HP) | `3.0 s` (`22.2` gauge) | `15.0 s` |

*Takeaway:* Regardless of enemy damage, draining a full `2× max HP` gauge at `20%` chip costs ~`40%` of the hero's HP bar—strong protection against packs without making holding RMB forever free.

---

## 4. HUD Bar, FX & SFX (`Proposal`, except "beside the HP bar" from design doc)

- **HUD bar (`scripts/ui/hud.gd`):** Place a compact `Bar` widget immediately **beside (to the right of) the HP bar** per design doc; exact layout `position = Vector2(516, 40)`, `size = Vector2(140, 26)` is `Proposal` (keeping `dash_pip` cleanly underneath the HP bar).
  - **Colours (`Proposal`):** Steel-amber/gold fill `Color(0.88, 0.72, 0.34)` while `> 25%`; warning muted orange `Color(0.85, 0.42, 0.22)` at `<= 25%`; dim slate-grey `Color(0.42, 0.40, 0.48)` while `0` (empty/recharging).
  - **Feedback (`Proposal`):** Reuses `Bar`'s white ghost drain on blocked hits; brief white border flash on each `+15%` refill tick; quick horizontal shake (`±4 px`, `0.15 s`) on rising-edge press (`block_held and not _prev_block_held`) while empty.
- **FX (`scripts/core/fx.gd`):** Keep existing white shield sparks on blocked hit (`hero.gd:707`); on empty (`block_gauge_emptied`), emit a wider pale-grey ring (`Fx.ring(pos, 1.0, Color(0.75, 0.72, 0.8), 0.25)`) + subtle `"GUARD EMPTY"` or icon pulse (no heavy hitstop/stun) (`Proposal`).
- **SFX (`scripts/core/sfx.gd`):** Existing `block` event on normal blocked hits; add two placeholder WAV events in Phase 1/3: `block_empty` (dull wooden/metal thud when gauge hits 0) and `block_refill_tick` (soft chime on first tick from 0 → usable, optional) (`Proposal`).

---

## 5. New Autotest Checks (8 Checks)

| # | Check Name | Setup | Action | Expected Result |
| --- | --- | --- | --- | --- |
| 1 | `block gauge initializes to 2x max HP` | Fresh Level 1 hero (`max_hp = 50`). | Read `hero.block_gauge` and `hero.block_gauge_max`. | Both equal `100.0`. |
| 2 | `blocked hit drains raw damage and deals 20% chip` | Hero blocking, facing monster (`damage = 5`, `is_blockable = true`). | Deliver 1 shield hit. | Result `&"blocked"`, `block_gauge == 95.0`, `hp == 49.0` (`-1.0` chip), `Engine.time_scale == 1.0` (no slow-mo). |
| 3 | `empty gauge exits block without stun` | Hero blocking with `block_gauge = 4.0`. | Deliver 1 shield hit (`damage = 5`). | Hit is still `&"blocked"` (`hp` takes chip `1.0`), `block_gauge == 0.0`, `hero.state == Hero.State.MOVE` (NOT `HURT` or stunned). |
| 4 | `cannot raise block while gauge is 0` | Hero in `State.MOVE` with `block_gauge = 0.0`. | Hold `block_held = true` for 5 ticks. | `hero.state` stays `State.MOVE`. |
| 5 | `gauge refills 15% every 2 s after 1 s delay` | Hero with `block_gauge = 0.0`, `_block_refill_wait = 1.0`. | Advance `0.9 s` → check; advance to `3.05 s` → check; advance to `5.05 s` → check. | At `0.9 s`: `0.0`; at `3.05 s`: `15.0` (block usable again); at `5.05 s`: `30.0`. |
| 6 | `blocking a hit resets refill delay` | Hero at `block_gauge = 50.0`, `_block_refill_wait = 0.0`, `_block_refill_tick = 1.8`. | Deliver 1 blocked hit (`damage = 5`). | `block_gauge == 45.0`; after `0.5 s`, `block_gauge` is still `45.0` (refill timer reset to `1.0 s`). |
| 7 | `flank/back hit and unblockable (red) hit bypass gauge` | Hero blocking with `block_gauge = 100.0`, `_iframes = 0.0`. | (a) Deliver swipe from `+100°` (`on_shield = false`, `is_blockable = true`); then reset `hero._iframes = 0.0`, return hero to `State.BLOCK` facing the attacker with `block_gauge = 100.0`; (b) deliver frontal hit with `on_shield = true` and `is_blockable = false` (`damage = 22`). | Both (a) and (b) return `&"hit"` (not `&"evaded"` or `&"blocked"`), full damage applied, and `block_gauge` stays `100.0` — proving `is_blockable = false` bypasses the shield even when `on_shield = true`. |
| 8 | `max HP change scales max gauge without cheating empty` | Hero at `max_hp = 50` (a) `block_gauge = 50.0` (50%); (b) `block_gauge = 0.0`. | Raise `max_hp` to `58` (Level 2 / gear). | `block_gauge_max == 116.0`; (a) `block_gauge == 58.0`; (b) stays `0.0`. |

---

## Changelog

- **2026-12-13 (Wave 2 fixes B1–B4 + Lior Q1 from `07_wave2_review.md`):** Fixed Check 7 to clear `_iframes`, re-raise block, and set `on_shield = true` on hit (b) (B1); labelled `3.0 s` first refill and usable-at-`15%` as `Decided (Lior, Dec 13, 07_wave2_review Q1)` and labelled fill-ratio scaling, respawn reset, HUD layout/colours/FX/SFX as `Proposal` (B2); wrote exact Kintsugi refill formula `block_gauge_max * 0.15 * (1.0 + 0.10 * n)` (B3); specified auto-raise on held RMB at first tick and rising-edge-only empty-gauge HUD shake (`Proposal`, B4).
- **2026-12-13 (R4 relabel from `05_wave1_fixes_review.md`):** Updated `block_move_speed_mult`/`block_knockback` label to `Decided (04_decisions D1)` and shield gear bonus label to `Decided (04_decisions D5)`.
