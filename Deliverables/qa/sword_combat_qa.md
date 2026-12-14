# Hakuyō — Sword & Combat Animation Visual QA Report

- **Tested worktree:** `C:\AI PROJECTS 2027\Hakuyo-wt\sword-stance` (PR #18 side-held `combat_idle` build; `moves.res` / `hero_moves.cfg` unchanged between `6cb9a59` and `79e99b0`)
- **Scene & Engine:** Combat arena (`scenes/main.tscn`), Godot 4.8-stable (GL Compatibility)
- **Method (read-only):** Multi-angle close-ups (`--pose-shots` at zoom `2.0 m`, `--review-clips` at `0.05 s` slow-motion steps from front `-135°`, side `-45°`, and back `45°`), F2 hitbox/sweep overlays (`--measure-shots` with `--measure-dump` so `assets.cfg` was never modified, `--block-shots`), and real-time arena filming + telemetry (`--qa --qa-only=jogprobe,moves,transitions,film`).
- **Evidence screenshots:** `Deliverables/qa/screenshots/` (26 curated PNGs)

---

## Executive Summary — Is It Good Enough?

**Verdict: Stance & combat walk are close (usable as a stepping stone, needs two polish fixes); full sword combat is NOT good enough yet.**

- **What works well:** The new side-held `combat_idle` and its upper-body blend onto combat walk/jog are stable and readable in motion — `jogprobe` confirms the tip stays above the hand in 3D space (`y 0.54–0.67 m` vs. hand `0.52–0.57 m`) with zero dipping, jitter, or snapping while running and stopping. The held `shield_block` pose reads clearly and keeps the left hand safely behind the buckler's front face (PR #16 fixed finger poke-through).
- **Why it is not good enough yet:**
  1. **Swings skewer the shield in live combat (High):** `sword_cut1` follow-through and `sword_cut2` wind-up stab the blade straight through the buckler mesh because the attack clips never pose the left/shield arm, leaving it floating up beside the left ear.
  2. **Old downward pose bleeds into combat (High):** Every swing starts and ends at `"base"` (`idle_stance`), so the sword visibly drops downward toward the hero's boots at the end of a combo before snapping back up into `combat_idle`.
  3. **Right-hand grip clips through the hilt everywhere (Medium–High):** The hero model's permanently open, splayed fingers pierce straight through the red wrapped sword grip in idle, walk, block, and all three cuts.
  4. **Hit 3 reads weak and narrow (High):** `sword_cut3` is a `27°`-wide vertical chop (`0.68 m` reach — shorter than Hits 1 & 2) that grazes within `2 cm` of the head and collapses into a thin edge-on sliver from the game camera.
  5. **Roll clipping & unarmed mode confusion (Medium–High):** Rolling passes the sword and shield straight through the hero's head/torso, and switching to Unarmed (`Q`) leaves the buckler visibly equipped on the left arm during idle/recovery (only vanishing mid-punch, while punches emit red sword-slash crescents).

---

## Checklist Review (Items 1–6)

### 1. Combat Idle (Sword Drawn) — Front, Side, Back
- **Blade direction & pitch:** In 3D (`blade = (0.82, 0.16, 0.55)`, `+9°` world elevation), the sword is held out right-forward and reads cleanly from the **back** (`03_combat_idle_back.png`). However, because the isometric orthographic camera looks downward, the `+0.55` forward component projects downward on screen: from the **front** (`01_combat_idle_front.png`) the blade reads flat-to-slightly-down, and from the **side** (`02_combat_idle_side.png`) it still reads noticeably angled downward toward the floor.
- **Shield placement:** Guards the left front cleanly in front view (`01_combat_idle_front.png`), with zero fingers poking through the front face. From the **back** (`03_combat_idle_back.png`), the buckler's molded back-strap sits above the tucked left forearm/sleeve rather than being gripped by the hand.
- **Sword hand grip:** Open, splayed fingers sit across and clip *through* the red grip (`01_combat_idle_front.png`, `02_combat_idle_side.png`), with the pommel jutting out past the palm toward the torso.

### 2. Walking & Jogging (Sword Drawn) — Front, Side, Back & Live Motion
- **Stability:** Very good. `pose_combat_walk_front/side/back` (`04_combat_walk_front.png`, `05_combat_walk_side.png`) and live arena `combat_jog` (`06_combat_jog_live.png`) maintain the exact side-held guard while legs stride smoothly underneath. No blade dip, no pop, no jitter.
- **Telemetry (`jogprobe`):**
  - `combat idle`: hand `(0.28, 0.50..0.51, fwd 0.13)`, tip `(0.67, 0.55..0.56, fwd 0.46..0.47)`
  - `combat walk / jog`: hand `(0.25..0.28, 0.52..0.57, fwd 0.13..0.20)`, tip `(0.55..0.67, 0.54..0.67, fwd 0.46..0.62)`
- **Minor visual notes:** Inherits the same side-view downward optical projection and open-finger hilt clip as `combat_idle`, plus minor dark sleeve/tunic stretch under the right armpit when running up-right (`06_combat_jog_live.png`).

### 3. All Three Sword Swings (Hits 1, 2, 3) — Slow-Motion & Live Combat
- **Hit 1 (`sword_cut1`, `0.45 s`, hit window `0.150–0.225 s`, reach `0.82 m`, arc `190°` centred `-31°`):**
  - Starts from the old downward `idle_stance` (`07_cut1_start_downward.png`), winds back right, whips right-to-left at `57.1 m/s` peak tip speed (only `75 ms` active window — triggers a `0.043 m` single-tick `RightHand` pop at `t = 0.17 s` in QA telemetry).
  - Follow-through (`t = 0.25 s`) drives the blade **through the lower rim of the buckler** (`08_cut1_followthrough_shield_clip.png`), while the unposed shield floats high beside the left ear.
  - F2 sweep (`09_cut1_f2_sweep.png`) is heavily right-biased (`arc_center = -31°`, farthest reach at `-65.7°`) and returns to the downward pose at `0.45 s`.
- **Hit 2 (`sword_cut2`, `0.45 s`, hit window `0.167–0.242 s`, reach `0.77 m`, arc `173°` centred `-18°`):**
  - Starts from the old downward pose, pulls across to the left for wind-up (`t = 0.10–0.15 s`), and **skewers straight through the center of the buckler** — clearly visible in both slow-motion close-up (`10_cut2_windup_shield_skewer.png`) and live combat (`11_live_combo_shield_skewer.png`).
  - In live play (`12_live_combo_cut2_arc_mismatch.png`), the red slash crescent floats high over the hero's hair/shoulders while the actual sword blade cuts low across the monster's waist.
  - Follow-through (`t = 0.25 s`) tucks the hilt into the right sleeve and returns to the downward pose at `0.45 s`.
- **Hit 3 (`sword_cut3`, `0.60 s`, hit window `0.225–0.300 s`, reach `0.68 m`, arc `27°` centred `-11°`):**
  - Starts from the old downward pose, raises overhead right beside the giant chibi head — **coming within `2 cm` of clipping the head (`blade-head +0.02@0.23`)** and visually overlapping the white hair (`13_cut3_head_graze_front.png`).
  - Chops vertically downward into a thin, edge-on dark sliver (`14_cut3_impact_edge_on.png`) that is mostly occluded by the hero's head when attacking away from camera, with a narrow `27°` hitbox (`15_cut3_f2_narrow_arc.png`) and shorter reach (`0.68 m`) than Hit 1 (`0.82 m`) or Hit 2 (`0.77 m`).
  - Ends in the old downward pose (`16_live_combo_recovery_dip.png`), causing a noticeable downward drop before snapping up into `combat_idle` (`17_live_combo_back_to_idle.png`).

### 4. Transitions (Idle ↔ Walk ↔ Swing ↔ Block ↔ Dash ↔ Hurt)
- **Idle ↔ Walk:** Clean and smooth with upper-body combat stance lock; minor planted-foot slide logged on sharp direction starts/stops (`loco (walking)` up to `0.57 m`, `loco` `0.83 m` in QA telemetry).
- **Swing → Combat Idle:** Broken visually — every swing finishes at `"base"` (`idle_stance`), dipping the blade straight at the boots (`16_live_combo_recovery_dip.png`) before raising back to `combat_idle` (`17_live_combo_back_to_idle.png`).
- **Attack → Block:** Mid-blend from Hit 1's left follow-through into `shield_block` drives the sword tip **through the buckler** (`22_attack_to_block_clip.png`).
- **Walk → Block & Swings → Walk:** QA monitor logs planted foot sliding during lunge/stop transitions (`sw_cut1` `0.25 m`, `sw_cut2` `0.17 m`, `sw_cut3` `0.26 m`, `block (walking)` `0.66 m`).
- **Dash (Roll):** Severe self-clipping while armed (`21_roll_self_clip.png`) — QA monitor recorded `285×` shield-in-head, `76×` left-hand-in-head, `56×` sword-in-body (`0.06 m` deep), and `33×` sword-in-head (`0.07 m` deep), plus an instant `167°` facing snap at `DASH t = 0.00`.
- **Getting Hit (`hurt`):** Plays Meshy's `hurt` clip; the shield flings back behind the left shoulder and the sword drops downward with the open hand flat against the crossguard (`23_get_hit_flinch.png`), with `0.15 m` foot slide.

### 5. Shield Block — Front, Side, Back & Live Recoil
- **Left hand & grip:** Good — PR #16's `(-0.05, 0.02, 0)` offset keeps the left hand and fingers completely behind the buckler's front face from front (`18_block_front.png`), side (`19_block_side.png`), and live blocked hits (`20_block_recoil_live.png`).
- **Pose clarity:** Clear chest-high guard facing dead-ahead (`18_block_front.png`) with crisp spark feedback on hit (`20_block_recoil_live.png`).
- **Issues found in block:**
  - The sword in `shield_block` (`blade = (0.2, -0.35, 0.92)`) still points **downward** toward the floor (`18_block_front.png`, `19_block_side.png`), clashing with the new side-held `combat_idle`.
  - From the right-side view (`19_block_side.png`), the hero's pale open right fingertips poke visibly out through the red wrapped hilt.

### 6. Fists Only (Unarmed `Q`) vs. Armed
- **Not clear enough visually:**
  - When switched to Unarmed (`Q`), the sword stays strapped visibly on the back **and the buckler shield remains equipped on the left hand during idle and movement** (`24_unarmed_idle_shield_still_on.png`).
  - The buckler only pops invisible *during* a punch (`25_unarmed_punch_red_slash.png`) and immediately pops back onto the arm after the punch ends.
  - Unarmed combat idle (`idle_combat`) is a deeply hunched crouch where the buckler hovers sideways in front of an open splayed hand (`24_unarmed_idle_shield_still_on.png`).
  - Punches use splayed open hands, slide heavily on the feet (`0.31–0.88 m`), and emit **giant red sword-slash crescents** (`25_unarmed_punch_red_slash.png`) that read like weapon slashes rather than fist impacts.
  - Even in armed **calm** idle (`26_calm_front_buckler_gap.png`), the buckler hangs beside the dangling open left hand with a visible air gap.

---

## Detailed Problem Log

| # | Problem (What Was Seen) | Move / State | View(s) | Severity | Screenshot |
| ---: | --- | --- | --- | --- | --- |
| 1 | **Sword skewers straight through center of buckler** during wind-up (`t = 0.10–0.15 s`) and Hit 1 → Hit 2 chain; left arm is unposed so shield floats high beside left ear. | `sword_cut2` / live combo | Front, Live 3/4 | **High** | `Deliverables/qa/screenshots/10_cut2_windup_shield_skewer.png`, `Deliverables/qa/screenshots/11_live_combo_shield_skewer.png` |
| 2 | **Sword clips through lower rim of buckler** at follow-through (`t = 0.25 s`) and during Attack → Block crossfade. | `sword_cut1`, Attack → Block | Front, Live 3/4 | **High** | `Deliverables/qa/screenshots/08_cut1_followthrough_shield_clip.png`, `Deliverables/qa/screenshots/22_attack_to_block_clip.png` |
| 3 | **All three swings start and end in the old downward `idle_stance`**, causing the blade to visibly drop to the boots after every combo before lifting back to `combat_idle`. | `sword_cut1–3` → `combat_idle` | Front, Live 3/4 | **High** | `Deliverables/qa/screenshots/07_cut1_start_downward.png`, `Deliverables/qa/screenshots/16_live_combo_recovery_dip.png`, `Deliverables/qa/screenshots/17_live_combo_back_to_idle.png` |
| 4 | **Hit 3 (`sword_cut3`) is a narrow `27°` vertical chop** (`0.68 m` reach, shorter than Hits 1–2) that comes within `2 cm` of clipping the head, collapses edge-on from the front, and hides behind the hero's head when attacking away from camera. | `sword_cut3` | Front, Side, F2, Live | **High** | `Deliverables/qa/screenshots/13_cut3_head_graze_front.png`, `Deliverables/qa/screenshots/14_cut3_impact_edge_on.png`, `Deliverables/qa/screenshots/15_cut3_f2_narrow_arc.png` |
| 5 | **Roll/Dash self-clipping while armed:** shield clips inside head (`285×`), left hand inside head (`76×`), sword through torso (`56×`, `0.06 m`) and head (`33×`, `0.07 m`), plus instant `167°` facing snap on roll start. | `roll` (`DASH`) | Live 3/4 | **High** | `Deliverables/qa/screenshots/21_roll_self_clip.png` |
| 6 | **Open, splayed right fingers pierce straight through the red sword grip** in combat idle, walk, block, and swings (hand mesh has open flat fingers; pommel juts past palm). | `combat_idle`, `combat_walk`, `shield_block`, `sword_cut1–3` | Front, Side | **Medium** | `Deliverables/qa/screenshots/01_combat_idle_front.png`, `Deliverables/qa/screenshots/02_combat_idle_side.png`, `Deliverables/qa/screenshots/19_block_side.png` |
| 7 | **Unarmed mode (`Q`) still shows buckler on left arm and sword on back** during idle/move; buckler pops invisible only mid-punch, and punches throw red sword-style slash crescents. | Unarmed (`idle_combat`, `punch1–3`) | Live 3/4 | **Medium** | `Deliverables/qa/screenshots/24_unarmed_idle_shield_still_on.png`, `Deliverables/qa/screenshots/25_unarmed_punch_red_slash.png` |
| 8 | **Hit 2 red slash VFX trail floats high above the actual sword blade** (arc renders near hair/shoulders while blade cuts low at waist). | `sword_cut2` (live combat) | Live 3/4 | **Medium** | `Deliverables/qa/screenshots/12_live_combo_cut2_arc_mismatch.png` |
| 9 | **`combat_idle` blade reads flat/downward from side view** (`+9°` world elevation projects downward under the ~40° orthographic camera tilt). | `combat_idle`, `combat_walk` | Front, Side | **Medium** | `Deliverables/qa/screenshots/02_combat_idle_side.png`, `Deliverables/qa/screenshots/05_combat_walk_side.png` |
| 10 | **Hit 1 single-tick animation pop & right-biased sweep:** `RightHand` jumps `0.043 m` (`RightForeArm` `0.032 m`) at `t = 0.17 s` (`57.1 m/s` peak tip speed); `75 ms` active window is biased `-31°` right (`reach_angle = -65.7°`). | `sword_cut1` | F2, QA telemetry | **Medium** | `Deliverables/qa/screenshots/09_cut1_f2_sweep.png` |
| 11 | **Sword points downward during held `shield_block`** (`blade = (0.2, -0.35, 0.92)`), inconsistent with side-held `combat_idle`. | `shield_block` | Front, Side, Live | **Medium** | `Deliverables/qa/screenshots/18_block_front.png`, `Deliverables/qa/screenshots/19_block_side.png` |
| 12 | **Planted foot sliding during combat transitions & punches:** `0.17–0.26 m` on `sword_cut1–3`, `0.31–0.88 m` on `punch1–3`, `0.66 m` entering block from walk, `0.15 m` in `hurt`, `0.57–0.83 m` on sharp loco stops/turns. | Swings, Block, Hurt, Loco, Punches | QA telemetry | **Medium** | *(Measured in `--qa --qa-only=moves,transitions,film`)* |
| 13 | **Shield flings behind left shoulder and sword drops down during `hurt` flinch.** | `hurt` | Live 3/4 | **Low** | `Deliverables/qa/screenshots/23_get_hit_flinch.png` |
| 14 | **Buckler back-strap misalignment & calm-idle hand gap:** in `combat_idle` back view, the buckler's inner strap floats above the tucked forearm; in `calm` idle front view, the buckler hovers with a small air gap beside the dangling open left hand. | `combat_idle`, `idle_calm` | Back, Front | **Low** | `Deliverables/qa/screenshots/03_combat_idle_back.png`, `Deliverables/qa/screenshots/26_calm_front_buckler_gap.png` |
| 15 | **Minor right-armpit sleeve/tunic skinning stretch** when the right arm holds out to the side in `combat_idle` / `combat_jog`. | `combat_idle`, `combat_jog` | Back, Live 3/4 | **Low** | `Deliverables/qa/screenshots/03_combat_idle_back.png`, `Deliverables/qa/screenshots/06_combat_jog_live.png` |

---

## Top 5 Recommendations for the Swing Redesign

1. **Base all swings (and `shield_block`) on `combat_idle`, and author seamless Hit 1 → Hit 2 → Hit 3 chain poses.**
   Replace `"base"` (`idle_stance`) as the `t = 0.0` and end key of `sword_cut1–3` with the side-held `combat_idle` pose (raised slightly to **~`+18°–22°` world elevation** so the blade reads genuinely level/upward even from the isometric side camera). Design Hit 1's follow-through on the left to flow directly into Hit 2's backhand coil, and Hit 2's right follow-through to launch straight into Hit 3's finisher — eliminating the downward boot-dip on combo recovery and the jarring wind-up reversals between chained hits.
2. **Explicitly key the left/shield arm on every frame of `sword_cut1–3` to eliminate shield-skewering.**
   Never leave the left arm unkeyed on a sword swing. During **Hit 1** (right-to-left) and **Hit 2** (left-to-right coil), pull the buckler **down-back and slightly left-outward** (e.g., `shield ≈ (-0.24, 0.44, 0.02)`, facing outward-left) as a natural counter-balance while the torso twists — keeping at least `10–15 cm` of clearance between the blade path and the buckler rim through wind-up, follow-through, and Attack → Block transitions.
3. **Replace Hit 3's narrow `27°` vertical chop with a wide horizontal/diagonal cleaving finisher (`~160°–170°` arc, `0.85 m` lunge, `D2`).**
   Vertical chops disappear edge-on under a 2.5D top-down camera, miss flanking enemies, and clip the chibi's oversized head. Make Hit 3 a heavy, telegraphed **wide diagonal-horizontal cleave** starting cleanly outside the right shoulder (never near the hair) and sweeping across the full front arc at chest height (`y ≈ 0.50–0.56 m`) with a pronounced torso twist, planted step-in (`feet=` track matched to the lunge), and strong follow-through — so it reads unmistakably bigger and more powerful than Hits 1 & 2 from every angle.
4. **Slow down the peak whip of Hits 1 & 2, center the arcs ahead of the hero, and sync the slash VFX trail height/plane to the blade.**
   Currently `sword_cut1` spikes to `57.1 m/s` (`0.043 m` single-tick pop at `t = 0.17 s`), packs its entire hit window into `75 ms`, and centers `-31°` off to the right. Spread the active swing smoothly across `~110–130 ms` (`t ≈ 0.14–0.26 s`), center Hit 1 and Hit 2 symmetrically across `-10°..+10°` in front of the hero so the visual cut matches where damage lands, and lock the red slash ribbon directly to the measured blade plane/height so it never floats over the hero's head like in Hit 2 (`12_live_combo_cut2_arc_mismatch.png`).
5. **Fix the right-hand sword grip (and unarmed/roll prop handling) alongside the swing pass.**
   Either curl the hero's right hand into a closed fist when armed (mesh/rig tweak or bone rotation if finger bones exist; otherwise adjust `[prop_sword]` `offset_position`/`offset_rotation_deg` so the hilt seats cleanly against the palm without fingertips poking out the far side of the red leather), keep the sword tucked outward-sideways (not downward) during `shield_block`, hide or tuck props cleanly during `roll` to clear the `374` dash self-clipping glitches, and hide the buckler consistently across *all* states when in Unarmed mode (replacing the red sword-crescent VFX with short white/amber fist impact bursts).
