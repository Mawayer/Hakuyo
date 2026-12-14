# Hakuyō — Sword & Combat Animation Visual QA Recheck

- **Tested project:** `C:\AI PROJECTS 2027\ChibiValley` (`main` branch, commit `2b6192c` after PR #19 slash redesign)
- **Scene & Engine:** Combat arena (`scenes/main.tscn`), Godot 4.8-stable (GL Compatibility)
- **Method (read-only):** Same capture battery as the first pass (`Deliverables/qa/sword_combat_qa.md`, left untouched) — `--pose-shots` at zoom `2.0 m`, `--review-clips=sword_cut1,sword_cut2,sword_cut3` at `0.05 s` steps from front (`-135°`), side (`-45°`), and back (`45°`), read-only F2 `--measure-shots` (with `--measure-dump` so `assets.cfg` was never written), and live arena `--qa --qa-only=jogprobe,moves,transitions,film` including `combo`, `punches`, `combat_jog`, `roll_block`, `roll_attack`, `roll_through`, `get_hit`, `chain_mix`, and `block_still`.
- **Recheck evidence screenshots:** `Deliverables/qa/screenshots_recheck/` (20 curated PNGs)

---

## Overall Verdict — How the Redesigned Combo Looks and Reads in Play

**Verdict: Good enough for core sword combat — a night-and-day upgrade over the first pass.**

The 1-2-3 sword combo now reads as one cohesive, weighty, readable combat kit in live play:
- **Seamless 1 → 2 → 3 flow:** Hit 1 coils cleanly right from `combat_idle`, sweeps level right-to-left (`193°`, `0.84 m`), and hands off directly into Hit 2's left-side backhand coil (`192°`, `0.84 m`), which flows right into Hit 3's deeper coiled leaping cleave (`190°`, `0.83 m`) and recovers straight back into side-held `combat_idle` with **zero downward boot-dip**.
- **Clean geometry & zero sword clipping:** Across all three cuts, full `1-2-3-1` chaining, Attack → Block, and armed rolls, the sword clears the head (`≥ +0.15 m` in cuts, `+0.07 m` in roll), torso (`≥ +0.06 m`), and buckler (`≥ +0.08 m` everywhere). Shield-skewering is completely gone.
- **Much smoother speed & hit windows:** Peak tip speeds dropped from a twitchy `57.1 / 41.9 m/s` down to a readable `22.3 / 22.6 / 20.3 m/s`, hit windows widened to `117 / 125 / 142 ms`, and the `RightHand` single-tick pop in Hit 1 is gone.
- **What still needs polish:** The two known unfixed items (shield/left-hand clipping through the head during roll, and the open-fingered right-hand grip) are still clearly visible; Hit 3's `0.85 m` leap lunge can slide `0.41 m` on cancel and carry the hero slightly past a point-blank enemy; the red slash ribbon still rides slightly high on Hits 2–3 from the back-3/4 camera; entering `hurt` from `combat_idle` produces a `0.067 m` `RightHand` pop; and Unarmed (`Q`) still leaves the buckler on the left arm outside punches.

---

## 1. Item-by-Item Audit Against First QA Report (`sword_combat_qa.md`)

| Old # | Previous Problem | Status | What Was Seen on `2b6192c` | Evidence |
| ---: | --- | --- | --- | --- |
| **1** | **Sword skewers center of buckler in `sword_cut2` wind-up & live Hit 1→2 chain** | **Fixed** | Buckler now drops cleanly to the left hip while the blade coils above/in front of it (`sword-shield +0.08 m` min across all cuts & `1-2-3-1`). Zero skewering in slow-mo or live play. | `Deliverables/qa/screenshots_recheck/06_cut2_windup_shield_clear.png`, `07_cut2_back_hip_tuck.png`, `13_live_combo_1to2_clear.png` |
| **2** | **Sword clips buckler rim at `sword_cut1` follow-through & Attack → Block** | **Fixed** | `sword_cut1` drops the buckler to the left hip before follow-through (`sword-shield +0.08 m`), and Attack → Block (`chain_mix_0045–0048`) transitions cleanly with zero blade-through-shield clipping (`sword-shield +0.14 m`). | `Deliverables/qa/screenshots_recheck/04_cut1_followthrough_clear.png`, `19_attack_to_block_clean.png` |
| **3** | **All 3 swings start & end in old downward `idle_stance` (boot-dip on recovery)** | **Fixed** | `rest_move="combat_idle"` works cleanly: `sword_cut1` starts in side-held `combat_idle`, `cut2`/`cut3` start on the prior hit's chain pose, and combo recovery sweeps smoothly back to side-held `combat_idle` with zero downward drop. | `Deliverables/qa/screenshots_recheck/03_cut1_start_combat_idle.png`, `16_live_combo_recovery_clean.png` |
| **4** | **Hit 3 (`sword_cut3`) narrow `27°` vertical chop, `2 cm` head graze, edge-on sliver** | **Fixed** | Completely rebuilt into a wide `190°` chest-height horizontal leaping cleave (`0.83 m` reach, `142 ms` active window, `blade-head +0.20 m` vs. old `+0.02 m`). Reads wide, powerful, and unmistakably clear of the head from front, side, back, and F2. | `Deliverables/qa/screenshots_recheck/09_cut3_coil_leap_side.png`, `10_cut3_cleave_front.png`, `11_cut3_followthrough_front.png`, `12_cut3_f2_sweep_190deg.png` |
| **5** | **Roll/Dash self-clipping while armed (sword & shield through head/body + `167°` facing snap)** | **Improved** *(sword Fixed; shield/hand & snap Unchanged)* | **Sword clipping is 100% Fixed:** putting the sword on the back during `roll` cleared all `56` sword-in-body and `33` sword-in-head glitches (`blade-head +0.07 m`, `blade-body +0.13 m`). **Still present (known):** shield (`330×`) and `LeftHand` (`88×`, `hand-head -0.07 m`) still clip through the head mid-roll, and roll start still snaps facing up to `130°` in one tick (`DESIGN x3`). | `Deliverables/qa/screenshots_recheck/17_roll_sword_on_back.png` |
| **6** | **Open, splayed right fingers pierce straight through the red sword grip** | **Unchanged** *(known)* | Still visible in `combat_idle`, `combat_walk`, `shield_block`, and all three cuts (`pose_block_side`, `sword_cut3_0150`, etc.) — pale fingertips protrude across/through the red leather hilt. | `Deliverables/qa/screenshots_recheck/02_block_side_sword_grip.png`, `09_cut3_coil_leap_side.png` |
| **7** | **Unarmed (`Q`) still shows buckler on left arm & sword on back outside punches; red sword-slash VFX on punches** | **Unchanged** | Unarmed idle/recovery still shows the buckler hovering sideways on the left arm (`punches_0005`), popping invisible only mid-punch, and punches still emit red crescent slash trails (`foot slide 0.30–0.88 m`). | *(Confirmed in live `punches` capture)* |
| **8** | **Hit 2 red slash VFX trail floats high above the actual sword blade** | **Improved** *(minor residual)* | Better centered horizontally (`arc_center +9.7°`), but from the back-3/4 game camera the red crescent on Hits 2 and 3 still renders visibly high near/above the hero's white hair (`height 0.60 / 0.57 m` projected over a leaning chibi silhouette). | `Deliverables/qa/screenshots_recheck/14_live_combo_cut2_arc_high.png`, `15_live_combo_cut3_cleave.png` |
| **9** | **`combat_idle` blade reads flat/downward from side view under isometric camera** | **Unchanged** | `combat_idle` keys were not changed (`blade = (0.82, 0.16, 0.55)`, `+9°`); `jogprobe` matches (`tip y 0.55–0.57 m`), so from side view the forward `+Z` projection still looks slightly angled down toward the floor. | *(Confirmed in `poses/pose_combat_side.png`)* |
| **10** | **Hit 1 single-tick `RightHand` pop (`0.043 m`, `57.1 m/s`) & `-31°` right-biased sweep** | **Fixed** | Peak tip speed dropped from `57.1` to `22.3 m/s`, hit window widened from `75 ms` to `117 ms`, sweep re-centered to `-12.3°` (`192.5°` symmetrical fan), and the `sw_cut1` single-tick pop is **0 occurrences**. | `Deliverables/qa/screenshots_recheck/05_cut1_f2_sweep_193deg.png` |
| **11** | **Sword points downward during held `shield_block`** | **Fixed** | `move_shield_block` now holds the sword out to the right side (`blade = (0.80, 0.10, 0.59)`), matching `combat_idle` nicely from the front. *(Side view shows the same slight isometric downward optical read as `combat_idle`, because `+0.59` forward projects downward.)* | `Deliverables/qa/screenshots_recheck/01_block_front_side_sword.png`, `02_block_side_sword_grip.png` |
| **12** | **Planted foot sliding during combat transitions & punches** | **Improved** *(standalone cuts & block Fixed/much better; cut 3 cancel Worse)* | Standalone `moves` foot slide dropped sharply: `sw_cut1` `0.05/0.06 m` (was `0.07/0.14`), `sw_cut2` `0.06/0.07 m` (was `0.06/0.08`), `sw_cut3` `0.04/0.04 m` (was `0.09/0.13`), `block + recoil` **`0.00/0.00 m`** (was `0.17/0.12`). **However**, during transitions/cancels `sw_cut3` worst slide rose to **`0.41 m`** (was `0.26 m`), `block (walking)` stayed `0.69 m`, `sw_cut1` cancel stayed `0.25 m`, `loco` `0.87 m`, and `punch1–3` stayed `0.31–0.88 m`. | *(Measured in `--qa --qa-only=moves,transitions,film`)* |
| **13** | **Shield flings behind left shoulder and sword drops down during `hurt` flinch** | **Worse** *(added a 1-tick pop)* | Same Meshy `hurt` clip, and transitioning into it from side-held `combat_idle` now triggers a `0.067 m` single-tick `RightHand` pop (`RightForeArm 0.031 m`) at `HURT t = 0.04 s` as the extended right arm snaps inward across the chest. | `Deliverables/qa/screenshots_recheck/20_hurt_righthand_pop.png` |
| **14** | **Buckler back-strap misalignment & calm-idle hand gap** | **Unchanged** | Buckler still hangs beside the dangling open left hand with a small visible gap in `idle_calm` front view, and inner back-strap still sits above the sleeve in `combat_idle` back view. | *(Confirmed in `poses/pose_calm_front.png`)* |
| **15** | **Minor right-armpit sleeve/tunic skinning stretch in `combat_idle` / `combat_jog`** | **Unchanged** | Unchanged (same `combat_idle` & hero mesh skinning). | *(Confirmed in `combat_jog`)* |

---

## 2. New Findings & Redesign Regression Check

1. **No clipping or popping inside the 1-2-3 sword combo itself:**
   - The pose baker's new clearance/continuity work paid off: zero `RightHand` / `RightForeArm` pops across all three cuts (the old `sw_cut1` `0.043 m` pop is gone), and `sword-shield >= +0.08 m`, `blade-body >= +0.06 m`, `blade-head >= +0.15 m` hold even across full `1-2-3-1` chaining.
2. **Sword-on-back around a roll (`roll_block`, `roll_attack`, `roll_through`):**
   - **Works cleanly overall:** The sword reliably moves onto the back during the roll (`17_roll_sword_on_back.png`) and returns to the hand as the roll exits into `combat_idle` or a buffered `roll_attack`, completely eliminating all sword-through-body/head glitches.
   - **Minor visual blip (Low):** On roll exit (`roll_block_0020.png`), the sword teleports instantaneously from back to hand while the roll clip's right arm is still low, causing a **1–2 frame downward-pointing sword flash** (`18_roll_exit_redraw_dip.png`) before snapping up into side-held `combat_idle` on the very next frame (`roll_block_0021.png`). Barely noticeable at 60 fps, visible when scrubbed frame-by-frame.
3. **Hit 3 (`sw_cut3`) `0.85 m` leap lunge — cancel foot-slide & point-blank overshoot (Medium):**
   - **Cancel foot-slide increased (`0.26 m → 0.41 m`):** While an uninterrupted `sw_cut3` has near-zero foot slide (`0.04 / 0.04 m`), cancelling `sw_cut3` into dash/move/block while the hero is mid-leap or right as the wide stance lands leaves `LeftFoot` sliding up to `0.41 m` in `[transitions,film]`.
   - **Point-blank overshoot in live combat:** In `combo` (`15_live_combo_cut3_cleave.png`), when Hit 3 starts right next to the monster after Hits 1–2, the `0.85 m` lunge carries the hero shoulder-to-shoulder *past* the monster's flank so the late follow-through swings past empty air to the monster's left (the hit still registers mid-lunge, so damage works, but the landing pose puts the hero slightly past the target).
4. **New single-tick `RightHand` pop entering `hurt` (`0.067 m`, Medium):**
   - Logged at `hero HURT t0.04 clip hurt` (`RightHand 0.067 m`, `RightForeArm 0.031 m`, `20_hurt_righthand_pop.png`). Not a cut bug, but noticeable when struck out of the new wide `combat_idle`.
5. **Unarmed `moves.clearance` quirk (Low / monitor note):**
   - `moves.clearance` now prints `blade-head +0.01@1.28` on `punch3` (and `+0.02` on `punch1`) because the sheathed sword on the hero's back comes within `1–2 cm` of the head when the punch leans back — visually fine since the sword is sheathed, just tight clearance on the sheath pommel.

---

## 3. Confirmation of Known Unfixed Items

1. **Shield and left hand passing through head during a roll — CONFIRMED STILL PRESENT:**
   - Visually visible mid-tumble (`17_roll_sword_on_back.png`) and confirmed by QA telemetry: `shield inside own head in dash (DASH)` (`330×`), `LeftHand inside own head in dash (DASH)` (`88×`, `hand-head -0.07 m`).
2. **Open-fingered sword grip — CONFIRMED STILL PRESENT:**
   - Open splayed fingers still visibly intersect/pierce the red wrapped sword hilt across `combat_idle`, `combat_walk`, `shield_block` (`02_block_side_sword_grip.png`), and `sword_cut1–3` (`09_cut3_coil_leap_side.png`).

---

## Top 5 Fixes Still Worth Doing (Most Important First)

1. **Fix shield & left-hand clipping through the head during `roll` (High — visual defect on every dodge).**
   Putting the sword on the back fixed sword clipping completely, leaving the buckler (`330×`) and `LeftHand` (`88×`) as the #1 remaining visual glitch in combat. Tucking/hiding the buckler onto the back (next to or behind the sword) during `roll` — or keying a clean chibi roll clip where the left arm stays out to the side — will wipe out over 400 dash clipping glitches at once. *(Bonus: delay the roll-exit sword redraw by ~2 frames until the torso is upright to remove the tiny downward redraw flash in `18_roll_exit_redraw_dip.png`.)*
2. **Fix the open-fingered sword grip (Medium–High — visible in every close-up and idle).**
   Curl the right hand into a closed grip when holding the sword (mesh/rig tweak if editing `hero.glb`, or re-seat `[prop_sword]` `offset_position`/`offset_rotation_deg` so the flat palm sits cleanly behind the hilt without pale fingertips piercing out the front of the red leather).
3. **Clean up Unarmed (`Q`) visual clarity and punch presentation (Medium — directly impacts D82 fists-first Area 1).**
   Hide the buckler consistently across *all* states when in Unarmed mode (not only mid-punch), hide or omit the back-sheathed sword when the hero doesn't own a sword yet (D82), replace the crouched `idle_combat` shield hover with an upright bare-handed guard, and swap the red sword-slash crescents on `punch1–3` for compact fist-impact bursts.
4. **Tighten Hit 3's `0.85 m` leap against close targets & cancel foot-slide (Medium — live combat feel).**
   Stop or dampen Hit 3's forward lunge once within contact distance of the locked target so the hero lands square in front of the monster instead of sliding past its shoulder (`15_live_combo_cut3_cleave.png`), and soften the `sw_cut3` cancel foot-blend (`0.41 m` slide) and `walk → block` foot-slide (`0.69 m`).
5. **Polish remaining visual seams: `hurt` blend pop, slash ribbon height, and isometric blade pitch (Low–Medium).**
   Increase the blend-in into `hurt` (or author a short hand-made `hurt` flinch from `combat_idle`) to remove the `0.067 m` `RightHand` pop (`20_hurt_righthand_pop.png`), nudge the Hits 2–3 red slash arc visual slightly lower (`~0.08–0.10 m`) so it hugs the sword instead of floating over the hero's hair (`14_live_combo_cut2_arc_high.png`), and optionally raise `combat_idle` & `shield_block` blade pitch from `+9°` to `+18°–20°` so the sword reads clearly level/raised even from the isometric side view.
