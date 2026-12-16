# Brief 07 Review — Rush and Aegis Impact

- **Reviewer:** Neon (Antigravity)
- **Date:** 2026-12-16
- **Reviewed files:** `Deliverables/astra/07-rush-anims/` (`review.html`, `NOTES.md`, `moves_patch.cfg`, `events.csv`, and keyframe inspections of all 6 preview GIFs)
- **Codebase baseline cross-checked (read-only; no Godot/autotests/git run):** `main` (`0409fef`, PRs #39 and #40 merged) — `scripts/actors/hero.gd`, `tools/pose_baker.gd`, `config/hero_moves.cfg`, `config/assets.cfg`, `assets/props/pike/pike.glb`, `scripts/actors/monster.gd`.

---

## Executive Verdict

**Needs targeted changes before / during implementation.**

Brief 07's pose data and timing tables are cleanly structured and well-documented, **but there is 1 direct contradiction against the stated design rules (plus 1 phrasing/behavior mismatch on Lancer E's thrusts), and 3 high-severity rig/baker/code risks** that will visibly break feel, clearance, or autotests if Claude merges `moves_patch.cfg` without adjustments:

1. **Direct contradiction (Blocker):** Lancer E Rush cancels its attack on an empty max-range run instead of finishing the attack at the end point.
2. **Design mismatch to confirm:** Lancer E Rush does **zero** thrusts during travel and all 3 thrusts only after stopping (the rule says *"on early contact it stops and finishes the remaining thrusts"*).
3. **High-severity baker risk:** `tools/pose_baker.gd:900–919` applies linear key interpolation (dropping `ease`) plus 3-pass Laplacian smoothing on `knight_impact` (shaving **~7 cm off all three thrust peaks**) and **12-pass** smoothing on `twin_rush`/`twin_impact` (blurring Swordsman E's 3-frame whip slash).
4. **High-severity clipping risk:** `move_knight_aegis` angles the `1.1 m` pike so its `0.363 m` rear butt swings to `(+0.049, +0.235, -0.328)` during the deep crouch (F7 and F31–F38), right through the crouched right hip/thigh/leg zone — and `pose_baker.gd:657–666` never checks the rear pike butt.
5. **High-severity timing & rim risks:** Catmull-Rom undershoot (`-2.40 mm` at F37.5) + uncalibrated buckler radius threaten the `0–3 mm` Aegis rim rule at `0.70×` rate; and current `hero.gd` has wall-time lunge/cancel gates (`0.35 s`, `0.65 s`) that will break `0.70×` slow Q if not moved to source-frame time.

---

## 1. Rule-by-Rule Compliance Matrix

| Design Rule | Brief 07 Status | Evidence & Notes |
| --- | --- | --- |
| **Lancer E Rush:** Tera-style charge on foot, shield forward, pike lowered | **PASS (pose)** | `move_knight_rush` F8–30 uses real alternating foot strides (`lift=0`), shield forward `(-0.138, 0.486, 0.312)`, pike lowered/level (`hand.y ≈ 0.391`, `blade.y = -0.048`, `tip.y ≈ 0.356 m`). |
| **Lancer E Rush:** about 28% slower than before | **PASS** | Old travel: `0.265 s` (`hero.gd:1920–1921`, `13.58 m/s`). New travel: F8–30 = `0.3667 s` for `3.6 m` (`9.82 m/s`) → **`-27.73%` speed** (`NOTES.md:54`, `events.csv:2–3`). Note brace doubled from 4 to 8 frames (`0.133 s`). |
| **Lancer E Rush:** 3 thrusts; on early contact it stops and finishes the remaining thrusts | **PARTIAL / AMBIGUOUS** | Stops immediately on enemy contact (F8–30) and runs 3 thrusts (`+6 / +14 / +22` in `knight_impact`), **but performs 0 thrusts during travel** — all 3 thrusts happen post-stop (`NOTES.md:41–43`). See **C2**. |
| **Lancer E Rush:** at max range with no hit it finishes the attack at the end point | **FAIL (Contradiction)** | `NOTES.md:11, 39, 44, 52`, `events.csv:4`, `review.html:7`, and `lancer-miss.gif` explicitly brake F30–40 with **no attack** when no enemy is contacted. See **C1**. |
| **Swordsman E Rush:** a run, then one wide slash hitting everyone in the frontal arc | **PASS** | `twin_rush` runs F7–23 (`0.2667 s`, `3.6 m`, `lift=0`) and transitions on contact/wall/max-range to `twin_impact` (21 frames), hitting all enemies in a frontal arc (`135°`, `1.05 m + radius`, once each) at `+8` frames (`NOTES.md:58–64`, `events.csv:10–13`). Watch baker smoothing (**R1**) and VFX arc mismatch (**R5**). |
| **Lancer Q Aegis Impact:** no block needed first; starts from idle, run, and combat stance | **PASS (spec)** | `NOTES.md:33, 68` removes the block window/source requirement and specifies entry from idle, travel, combat, or held guard via a `0.06 s` blend. Watch stowed-pike draw transition (**R4**). |
| **Lancer Q Aegis Impact:** shield rim lands `0–3 mm` off the ground | **UNVERIFIED / AT RISK** | `move_knight_aegis` targets `shield.y = 0.1836 m` F30–38 (`NOTES.md:70`), but Godot rig calibration is pending, `F37.5` has a `-2.40 mm` Catmull-Rom dip, and buckler `size=0.36` (`R ≈ 0.180 m`) puts the uncalibrated rim near `+3.6 mm`. See **R3**. |
| **Q for both classes:** normal speed after a successful 3-hit basic combo, about 30% slower otherwise | **PASS (rate)** | `1.00×` vs `0.70×` playback rate (`-30%` speed / `+42.86%` duration: Aegis `0.883 s → 1.262 s`, Crosscut `0.600 s → 0.857 s`, `NOTES.md:21`, `events.csv:14–37`). Edge cases on Swordsman's 4th cut & grace timer need explicit rules (**T3**). |
| **Both Rush skills & Aegis Impact:** resist interruption but still take damage | **PASS (spec)** | `NOTES.md:19, 33` resists stagger and forced displacement, removes `slam_evade` air immunity for class Aegis, keeps normal incoming damage and lethal outcomes, and leaves Crosscut interruptible. Needs careful `hero.gd:receive_hit` wiring (**R6**). |

---

## 2. Contradictions Against the Design Rules

### C1 — Blocker: Lancer E Rush skips the attack at max range on a miss
- **Rule:** *"at max range with no hit it finishes the attack at the end point."*
- **What Brief 07 specifies:**
  - `NOTES.md:11`: `Lancer E · travel or miss | F0–30 travel phase plus F30–40 brake on miss / 0.6667 s total on miss | None`
  - `NOTES.md:39`: *"Lior revised the trigger to enemy impact only... Swordsman E keeps its own endpoint slash rule."*
  - `NOTES.md:44`: *"On a wall or at empty range, use only the F30–40 brake... Do not enter knight_impact."*
  - `events.csv:4`: `Lancer E,knight_rush,cast,40,1,0.666667,end_if_miss,3.6`
  - `review.html:7` & `lancer-miss.gif`: *"No enemy contact means no attack."*
- **Impact & Fix:**
  - **Good news on pose data:** `move_knight_rush` at F30 (`t=0.5`, line 17) and `move_knight_impact` at F0 (`t=0`, line 44) are **identical in every pose and foot field** (`hand (0.225, 0.391, -0.046)`, `blade (0.046, -0.048, 0.998)`, `shield (-0.138, 0.486, 0.312)`, `twist -20`, `lean 18`, `drop 0.078`, `lfoot (0.023, 0, 0.107)`, `rfoot (-0.019, 0, -0.105)`). Claude does **not** need new animation keys to make max range transition cleanly from `knight_rush` F30 → `knight_impact` F0.
  - **Paired code bug to avoid:** `NOTES.md:42–43` locks all three `knight_impact` thrusts strictly to the single captured `_rush_enemy` (*"Capture that enemy... Each beat can hit only that enemy once"*). If Lancer E transitions to `knight_impact` at max range with **no collision**, `_rush_enemy` is `null` — which would make the endpoint thrusts whiff even on an enemy standing right in front of the endpoint! Claude must evaluate each thrust against the nearest valid enemy inside the frontal cone (`1.05 m`, `42°` — or prefer `_rush_enemy` when valid, falling back to frontal cone check).
  - **Clarification needed for walls:** If empty max range finishes with `knight_impact`, confirm whether hitting a **wall** early also triggers `knight_impact` (matching Swordsman E) or brakes via F30–40.

### C2 — Spec Ambiguity: "finishes the remaining thrusts" vs zero thrusts during travel
- **Rule:** *"3 thrusts, about 28% slower than before; on early contact it stops and finishes the remaining thrusts"*
- **What Brief 07 specifies:** `knight_rush` F0–30 has **zero thrusts** (the right hand stays fixed at `hand (0.225, 0.391, -0.046)` throughout travel) and `knight_impact` executes **all 3 thrusts after stopping** (`+6 / +14 / +22` frames after contact).
- **Why flag it:** If "remaining thrusts" meant thrusting *during* the charge (e.g., 1–2 thrusts mid-charge, stopping on contact to finish the rest), Brief 07 does not implement that. If Lior is happy with *"steady shield-forward charge → stop → 3 rapid thrusts"*, no pose redo is needed — **just note the lock-in duration consequence** below (**T1**).

---

## 3. Timing & Feel Concerns

### T1 — Lancer E total commit duration (`1.033 s`) & missing recovery cancel
- With `F0–30` travel (`0.500 s`, including an **8-frame / `0.133 s` brace** — double the old `0.067 s` brace) + `32-frame` `knight_impact` (`0.533 s`), a max-range or late-contact Lancer E locks the hero for **`62 frames = 1.033 s`** (old `knight_rush` was `0.45 s` / `0.367 s` impact).
- Unlike the old `hero.gd:1945, 1966` (which allowed backstep/dash cancel in late recovery), `NOTES.md` and `events.csv` specify **no late-recovery cancel** on either `knight_impact` or `twin_impact` (nor on `knight_aegis` or `twin_cross`!). Taking full incoming damage with hyper-armor for `> 1.0 s` with zero recovery cancel after the 3rd thrust (`+22` → `+32` = `0.167 s` dead time) may feel sluggish. Recommend allowing backstep/block/move cancel in late recovery (e.g., after `+26` on `knight_impact`, `+15` on `twin_impact`).

### T2 — Lancer E 3-thrust cadence (`8 frames / 0.133 s` per thrust) risks reading as a jitter
- In `move_knight_impact`, each thrust cycle is only **8 frames** (`0.133 s`): 3 frames cock-to-peak (`F3→F6`, `F10→F14`, `F18→F22`) with `0 / 0 / 0.055 s` hitstop (`NOTES.md:56`).
- On top of that, `pose_baker.gd` currently smooths `knight_impact` (see **R1**), cutting extension by ~7 cm. Even without smoothing, three near-identical straight jabs (`blade.x = -0.135`, `hand.y` only varies `0.423 / 0.464 / 0.432 m` — 4 cm!) in `0.267 s` with zero hitstop on beats 1–2 risk visually blurring into a rapid shake rather than three distinct readable thrusts. Adding crisp tip-flash VFX, escalating audio pitch across thrusts 1/2/3, and removing baker smoothing on `knight_impact` are strongly recommended.

### T3 — Q `0.70×` slow rate: duration feel & combo-eligibility edge cases
- **Slow Aegis Impact (`1.262 s` total, `0.738 s` to hit, `0.571 s` airborne):** Because air invulnerability (`slam_evade`) is removed while hyper-armor keeps the hero taking damage, hanging in the air for `0.57 s` on a no-combo Q is a big vulnerability window. Worth playtesting closely against fast cultists.
- **Swordsman 4-hit basic combo eligibility (`NOTES.md:21`):** Astra proposes unlocking `1.00×` Q after the 3rd landed basic strike and keeping it alive through cut 4. Claude needs to decide two concrete edge cases:
  1. If the player whiffs cut 1 and lands cuts 2, 3, and 4 (3 landed hits total in one chain), does that count? (Suggested: track `basic_hits_landed_in_chain >= 3`, reset when returning to calm/move after combo end or timeout.)
  2. **Do NOT reuse `_combo_timer`** (`hero.gd:899, 1466`, `1.6 s`) for Q-speed eligibility — `record_skill_hit()` refreshes `_combo_timer` on every skill hit, which would let Rush/Spin accidentally keep fast-Q alive indefinitely. Use a dedicated `_q_combo_ready_timer` set only by basic combo hits (`_land_hit`), cleared on Q start, timeout, hurt/death, or class switch.
- **Hardcoded wall-time timers in `hero.gd` will break `0.70×` Q:**
  - `hero.gd:797`: `_lunge_left = 0.35` (real seconds). At `0.70×` rate, `F7..F28` lasts `0.500 s`, so `_lunge_left = 0.35` would stop horizontal movement mid-air at `F21.7`!
  - `hero.gd:839–843`: Aegis recovery cancels are hardcoded at `state_time >= 0.65 / 0.73 / 0.78`. At `0.70×` rate, **`0.65 s` is BEFORE the landing hit at `0.738 s`** — letting players dash-cancel Aegis mid-air before it lands!
  - `hero.gd:1920–1921, 1948–1956`: Crosscut travel (`0.083..0.18 s`), trails (`F9..F22`), hits (`F12`, `F18`), dash cancel (`F25`), and end (`F36`) all use real `state_time`. Every single one must move to `source_frame = elapsed_active_s * 60.0 * q_rate` (matching `NOTES.md:23`).

---

## 4. Clipping, Baker, Readability & Implementation Risks

### R1 — HIGH: `tools/pose_baker.gd:900–919` arm smoothing degrades `knight_impact`, `twin_rush`, and `twin_impact`
`pose_baker.gd:900–919` intercepts `arm_keys` for `twin_*` and `knight_impact`:
1. Line 913 uses **plain linear `inverse_lerp`**, silently discarding Astra's authored `ease="in"` / `"out"` / `"inout"` curves.
2. Lines 915–918 run **Laplacian smoothing** (`0.46` neighbor blend):
   - **3 passes on `knight_impact`:** Because the three thrust peaks (`F6`, `F14`, `F22`) are only 1–2 frames wide, 3 passes flatten peak forward reach by **`6.9–7.4 cm`** (`hand.z`: `0.321 → 0.247 m`, `0.333 → 0.260 m`, `0.359 → 0.290 m` in simulation).
   - **Asymmetric seam:** `knight_rush` is *not* in line 900, while `knight_impact` *is*, so F0→F1 diverges slightly despite matched keys.
   - **12 passes on `twin_rush` and `twin_impact`:** `move_twin_impact` is only 21 frames long with a razor-sharp 3-frame slash whip (`F5 hand.z=-0.032` → `F8 hand.z=+0.320` → `F11 blade.x=-0.952`). **12 passes of `0.46` Laplacian smoothing will severely damp the whip-slash silhouette and shorten peak sweep reach.**
- **Recommendation:** Audit `pose_baker.gd:900–919` when baking Brief 07 — disable or sharply reduce smoothing (e.g., `0` passes on `knight_impact`, `0–2` passes on `twin_impact`), respect `ease`, and verify joint-jump warnings (`--bake-moves --verify`) on the real rig.

### R2 — HIGH: Pike rear butt (`-0.363 m`) risks passing through right hip/thigh/boot in `move_knight_aegis` (and `pose_baker.gd` doesn't check it)
- Measured `assets/props/pike/pike.glb` bounds: `min.y = -0.330`, `max.y = +0.670` (`config/assets.cfg:157` `size = 1.1 m`) → rear butt extends **`0.363 m` behind `RightHand`**, tip extends `0.737 m` forward.
- In `move_knight_aegis`, the pike is swung ~`30°` outward to the right (`blade.x = +0.472..+0.501`) while the hero drops into a deep forward crouch (`drop = 0.211–0.219`, `lean = 39–42°`, `twist = -31°`):
  - **F7 (takeoff gather):** `hand = (+0.233, +0.352, -0.052)` → **butt = `(+0.051, +0.295, -0.361)`**
  - **F31 (slam impact):** `hand = (+0.226, +0.309, -0.013)` → **butt = `(+0.052, +0.252, -0.327)`**
  - **F33 (deepest compression):** `hand = (+0.223, +0.298, -0.016)` → **butt = `(+0.049, +0.235, -0.328)`**
  - Along the rear shaft (`z ≈ -0.08..-0.22`, `y ≈ 0.25..0.28 m`), the shaft crosses **`x ≈ +0.10..+0.16 m`** directly through the crouched right hip/thigh/calf volume (`rfoot` sits at `(+0.029, 0, -0.077)`).
- **Blind spot in baker:** `tools/pose_baker.gd:657–666` (`_check_clear`) only checks `bw[0]..bw[1]` (the outer 45% spearhead!) against head/torso and `grip..bw[1]` (forward half) against the shield — **it never checks `grip..butt` against hips/thighs/legs**.
- **Recommendation:** Extend `_check_clear` in `pose_baker.gd` to check the full pike shaft (`butt..tip`) against hip/thigh/leg capsules, and reduce `blade.x` outward yaw on `move_knight_aegis` F7 & F30–F39 (or shift `hand.x` further right `+0.26..+0.28`) so the rear shaft stays cleanly outside the right hip and leg.
- *(Note: In `move_knight_rush` and `move_knight_impact`, `blade.x` stays much straighter at `+0.046..-0.135`, keeping `butt.x` outside at `+0.181..+0.217`, though the thrust peaks at `hand.x = +0.155..+0.166` still warrant a visual shoulder/ribcage check in Godot.)*

### R3 — HIGH: Aegis Impact shield rim `0–3 mm` ground clearance — Catmull-Rom dip & uncalibrated radius
- `move_knight_aegis` holds `shield.y = 0.1836 m` across F30, F31, F33, F37, F38 (`face.y = -0.017`).
- Three risks require Godot `--bake-moves --verify` calibration (`_shield_probe` enabled for `knight_aegis` in `pose_baker.gd:151`):
  1. **Uncalibrated starting height:** `config/assets.cfg:169` has buckler `size = 0.36` (`R ≈ 0.180 m`). At `shield.y = 0.1836 m`, an exact `0.180 m` radius puts the rim at **`+3.6 mm`** (over the `0–3 mm` ceiling!).
  2. **Catmull-Rom undershoot at F37.5:** Because F39 jumps up to `0.222 m`, Catmull-Rom pulls `shield.y` **down `-2.40 mm`** at `F37.5` (`0.1836 → 0.1812 m`). If calibrated to `+1.5 mm` at integer frames, `F37.5` (sampled directly at `0.70×` rate) would dip to **`-0.9 mm` (into the floor)**.
  3. **Body rise during hold (F37 → F38):** Between F37 and F38, `drop` rises `0.215 → 0.181` and `lean` rises `41° → 35°` while `shield.y` stays constant; Godot's quaternion slerp between integer baked frames can arc the shield vertically mid-frame at `0.70×` playback. Keep `drop` and `lean` steady through F38 (or verify subframe rim heights at both `1.00×` and `0.70×`).

### R4 — MEDIUM: Stowed-pike draw pop when casting Aegis Impact from idle or run
- `move_knight_aegis` F0 starts in `knight_ready` (pike drawn in `RightHand`). When cast directly from **calm idle or out-of-combat run**, the pike is sheathed on `Spine`.
- Switching parent from `sheath_holder` to `weapon_holder` on frame 0 while the arm blends from `idle_calm`/`run` to `knight_ready` over `0.06 s` (3–4 frames) can briefly swing the `1.1 m` pike across the torso/legs. Also verify `_redraw_wait` (`hero.gd:498`) does not leave the pike stuck on the back if Q is pressed right after a backstep.

### R5 — MEDIUM: Swordsman E fast blade turn (`F3→F7`) and visual-vs-hitbox arc mismatch
- In `move_twin_rush`, the left sword rotates `103°` (`F3 (-0.872, -0.35, 0.339)` → `F7 (-0.263, -0.21, -0.941)`) and right sword `95°` in 4 frames (`~25°/frame`), very close to `pose_baker.gd:688`'s `30°/frame` joint-jump warning — verify with `--bake-moves`.
- In `move_twin_impact`, the right blade sweeps visually from `+78°` (`F5`) to `-78°` (`F11`) = **`~156°`**, while `NOTES.md:64` proposes a **`135°` / `1.05 m`** hit arc and current `hero.gd:1996` draws a **`111°` / `0.83 m`** `Fx.slash`. Update the VFX arc/radius to match the real hit arc (`135°`, `1.05 m`) so hit registration matches what the player sees.

### R6 — MEDIUM: Hyper-armor (`receive_hit`) & unblockable-attack edge case
- `hero.gd:1525–1569` currently sets `_knock = hit.knock_dir * hit.knockback` and enters `State.HURT` on every non-evaded, non-blocked hit (except `State.GUARD_BREAK`). For Rush (both classes) and Aegis Impact:
  - Suppress `State.HURT` transition AND `_knock` displacement.
  - Keep `_apply_damage(hit.damage)`, damage popup, flash, hurt SFX, `_iframes`, and lethal `_die()` when `hp <= 0`.
  - Confirm whether **unblockable red attacks** (`hit.unblockable`) are also hyper-armored (still dealing full damage without interrupting) or should interrupt.
  - Keep **Swordsman Q Crosscut** interruptible (the design rule lists only *"Both Rush skills and Aegis Impact"*).

### R7 — LOW: Preview GIFs are 2D pose studies, not Godot 3D renders
- As `NOTES.md:3` discloses, all six GIFs in `review.html` are 2D illustrated figures at half speed; none validate the real chibi 3D rig (oversized head, `1.1 m` pike mesh, buckler rim thickness, or actual skinning). Treat Godot bake + in-game visual capture as mandatory before sign-off.

---

## 5. Priority Action List for Claude (Before Merge)

1. **P0 (Rule fix):** Make Lancer E Rush transition from `knight_rush` F30 → `knight_impact` F0 on empty max range (finishing the 3 thrusts at the endpoint), and allow `knight_impact` to target the nearest enemy in the frontal cone when `_rush_enemy` is `null` (confirm wall-stop rule and C2 with Lior).
2. **P0 (Baker & clipping):** Fix `pose_baker.gd` arm smoothing on `knight_impact` / `twin_impact` (**R1**), add rear pike-butt clearance check to `_check_clear` (**R2**), and adjust `move_knight_aegis` F7 / F30–F39 pike angle so the butt never passes through the right hip or leg.
3. **P0 (Aegis rim & slow-Q clock):** Enable `_shield_probe` on `knight_aegis`, calibrate F30–F38 to `0–3 mm` across both `1.00×` and `0.70×` subframes (**R3**), and migrate all Aegis/Crosscut travel, hit, trail, and cancel gates to source-frame time (**T3**).
4. **P1 (Hyper-armor & Q eligibility):** Implement hyper-armor cleanly in `hero.gd:receive_hit` (no knockback/hurt, full damage + lethal death, no `slam_evade`, Crosscut still interruptible) (**R6**), and add a dedicated basic-combo 3-hit eligibility tracker separate from `_combo_timer` (**T3**).
5. **P2 (Polish):** Match Swordsman E `Fx.slash` to `135° / 1.05 m` (**R5**), check idle/run stowed-pike draw on Aegis (**R4**), and consider late-recovery cancels on Rush follow-ups (**T1**).
