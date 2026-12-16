# Manual Playtest Checklist — Next Combat PR (Brief 07 + Combat Updates)

- **Prepared by:** Neon (Antigravity)
- **Date:** 2026-12-16
- **Scope:** Manual playtest verification for the upcoming combat PR (fists reach, Lancer E Rush, Swordsman E Rush, Lancer Q Aegis Impact, combo vs no-combo Q speed for both classes, 5 s combat stance timeout, no kill pause anywhere, WASD-only facing + switch back to mouse facing, and pike rear-end hip/leg clearance).

---

## Quick Setup & Useful Test Keys

Launch with `run_game.bat` (starts in the combat arena in **class mode** on **Fists**).

| Key | Use during this checklist |
| --- | --- |
| `1` / `2` / `3` | Switch class: **1 = Fists**, **2 = Lancer (pike + shield)**, **3 = Swordsman (twin swords)** (close `T` first) |
| `T` | Monster spawner (`1–4` type, `,` / `.` count, `G` spawn, `X` clear) — useful for multi-target tests |
| `F2` | Toggle hitboxes, swept blade path, facing arrow (green), and aim ring (pink) |
| `F3` | Stats panel (check live HP, cooldowns, facing toggle if exposed here, or adjust enemy HP for quick kills) |
| `F7` | Toggle monsters passive (safe positioning & reach tests) / active (damage, hyper-armor & lethal tests) |
| `F8` | Toggle God Mode (**keep OFF** for damage/lethal tests) |
| `F9` | Respawn monster immediately |
| `Mouse Wheel` / `=` / `-` | Zoom in close for shield-rim (`0–3 mm`) and pike rear-end hip/leg clipping checks |
| `H` | Controls panel (verify updated labels if needed) |

---

## 1. Fists Reach (`1` — Fists)

### [ ] PT-01 · Fists close & edge-of-reach 3-hit combo (passive enemy)
- **What to do:** Press `1` (Fists) and `F7` (monsters passive). Stand right in front of a cultist and press `LMB` 3 times for the full 3-punch combo (`right straight → left jab → rising uppercut`). Then step slightly back until you are at comfortable melee spacing (a fist-length gap, not touching chests) and repeat the 3-hit combo. Toggle `F2` on for one repeat to compare visual fist contact vs hitbox.
- **What should happen:** All 3 punches connect cleanly at close and natural melee range without needing to push/clip into the monster's body. Hit 3 (rising uppercut) connects reliably after hit 2 without whiffing due to knockback or shorter reach.
- **What counts as a fail:** Punches visually hit the monster's chest/mask but deal no damage; hit 3 whiffs on a stationary enemy after hits 1–2 landed; or fists land hits from an obviously fake air-gap well outside visual reach.

### [ ] PT-02 · Fists whiff boundary & live moving enemy
- **What to do:** Step clearly out of arm's reach (~1.2–1.5 m away) and throw all 3 punches (note lunge). Then press `F7` (monsters active) and fight 2–3 enemies normally with Fists.
- **What should happen:** Attacks from clearly out of range miss cleanly (no phantom hits). In live combat, closing in and punching feels fair and responsive without awkward whiffs at body-to-body range.
- **What counts as a fail:** Phantom hits from far away, or constant missed punches while standing face-to-face with an approaching cultist.

---

## 2. Lancer E Rush (`2` — Lancer)

### [ ] PT-03 · Lancer E charge look, speed (~28% slower), and max-range miss finish
- **What to do:** Press `2` (Lancer) and `F7` (passive). Face open arena space (no enemy or wall within 4 m) and press `E`. Repeat once zoomed in (`Wheel`).
- **What should happen:** Hero charges **on foot** (running strides, not sliding/hovering), shield held forward, pike lowered/level beside the shield, visibly **slower and weightier (~28% slower)** than the old burst dash. Upon reaching max range (`~3.6 m`) with no enemy hit, the hero **finishes the 3-thrust attack at the end point** instead of just braking with no attack. Cooldown is `5 s`.
- **What counts as a fail:** Hero hovers/skates instead of running on foot; charge speed feels unchanged/instant; pike points up or swings wildly during travel; or the hero stops at max range and **never performs the thrusts**.

### [ ] PT-04 · Lancer E early contact & point-blank contact
- **What to do:** Position a passive cultist ~1.5 m ahead (early contact) and press `E`. Repeat standing point-blank (~0.6 m) right in front of the cultist, and again near max range (~3.2 m). Watch damage numbers and hit count.
- **What should happen:** On enemy contact, forward movement **stops immediately** (no pushing through or skating past the target) and the hero **finishes all 3 thrusts** into the target, dealing 3 distinct damage popups/sparks (no phantom hit during travel before contact; final thrust knocks back/staggers cleanly). Point-blank starts still connect all 3 thrusts cleanly.
- **What counts as a fail:** Hero slides through or past the enemy; deals damage before contact; deals only 1 hit (old shield-hit behavior) or skips thrusts; misses thrusts 2–3 because thrust 1 knocked the enemy out of reach; or hits an enemy behind a solid wall/pillar.

### [ ] PT-05 · Lancer E hyper-armor (resists interruption, still takes damage & can die)
- **What to do:** Turn `F7` OFF (monsters active) and `F8` OFF (God Mode off). Wait for a cultist to wind up a swing, then press `E` directly into or through the swing so you get struck mid-charge AND once during the 3-thrust follow-up. Repeat when your HP is low (use `F3` to set Hero HP to ~10) so the enemy hit is lethal.
- **What should happen:** Hero **does NOT stagger, cancel, or get knocked back** — the charge and thrusts continue uninterrupted — **and HP visibly drops** with damage popup/flash/hurt sound. When HP reaches 0 during Rush, the hero **dies normally**.
- **What counts as a fail:** Enemy hit cancels Rush into hurt/stagger or knocks the hero off course; hero takes 0 damage (invulnerable) or auto-blocks the hit; or hero survives a lethal blow at 0/1 HP.

---

## 3. Swordsman E Rush (`3` — Swordsman)

### [ ] PT-06 · Swordsman E run + single wide frontal-arc slash (group hit)
- **What to do:** Press `3` (Swordsman) and `F7` (passive). Use `T` to spawn 3–4 cultists clustered side-by-side in a wide frontal group ~2–3 m ahead, close `T`, and press `E` into the cluster. Repeat into open empty space (max range) and into a wall.
- **What should happen:** Hero sprints forward with blades held low/back, stops on first enemy/wall/max range, and executes **one wide frontal-arc slash** that hits **every** enemy in the frontal arc **once each** (not just one target, and no double-hits on the same enemy). On open ground at max range, hero still finishes with the wide slash at the end point. Cooldown is `3 s`.
- **What counts as a fail:** Only hits 1 enemy when multiple enemies stand inside the slash arc; deals damage during the run before the slash; double-hits the same enemy; skips the slash at max range; or the visual slash VFX doesn't roughly match who gets hit.

### [ ] PT-07 · Swordsman E hyper-armor (resists interruption, still takes damage & can die)
- **What to do:** Turn `F7` OFF (active) and `F8` OFF. Cast `E` into an active monster's attack so you are hit during the run and during the slash wind-up. Repeat at low HP (`F3` HP ~10) to test lethal damage.
- **What should happen:** Hero resists stagger and knockback, finishes the run and wide slash uninterrupted, takes full HP damage with hurt feedback, and dies normally if the hit is lethal.
- **What counts as a fail:** Rush gets interrupted or knocked back; hero is invulnerable during Rush; or hero fails to die on lethal damage.

---

## 4. Lancer Q Aegis Impact (`2` — Lancer)

### [ ] PT-08 · Aegis Impact without blocking — from idle, run, and combat stance
- **What to do:** Press `2` (Lancer), `F7` (passive). Do **NOT** block any attack.
  1. Wait until the hero relaxes into **calm idle** (pike stowed on the back), then press `Q`.
  2. Wait 5 s for cooldown and relax again; hold `WASD` to **run out of combat** (pike stowed on the back), then press `Q`.
  3. Attack once (`LMB`) to enter **combat stance** (pike drawn), wait for the swing to finish, then press `Q`.
  4. Optional: hold `RMB` (guard, no hit blocked) and press `Q`.
- **What should happen:** `Q` fires immediately in **all three states (calm idle, run, combat stance — plus guard)** with **no prior blocked hit or counter window required**. Pike and shield equip cleanly on stowed entries with no one-frame duplicate weapon, invisible weapon, or wild snap. Cooldown is `5 s`.
- **What counts as a fail:** `Q` refuses to fire without blocking first; HUD still demands a block window; pike stays stuck on the back during Aegis Impact; or weapon duplicates/pops wildly during idle/run entry.

### [ ] PT-09 · Aegis Impact shield rim lands `0–3 mm` off the ground
- **What to do:** Zoom all the way in (`Mouse Wheel`) from a low/side perspective (test facing left, right, and toward the camera). Cast `Q` both at **normal speed** (after a 3-hit basic combo) and **slow speed** (raw from idle/stance). Watch the bottom edge of the buckler closely from impact through the planted hold.
- **What should happen:** The shield's bottom rim lands virtually flush with the floor (`0–3 mm` hairline clearance) — visibly touching/skimming the floor cleanly through the impact hold, **neither sinking into the floor nor floating noticeably above it**, at both fast and slow playback speeds. Golden shockwave ring expands cleanly from the landing rim.
- **What counts as a fail:** Bottom of the buckler clips visibly underground (rim cut off by the floor plane), hovers noticeably in mid-air (clear gap/shadow under the rim), or dips underground mid-hold during the slower `0.70×` version.

### [ ] PT-10 · Aegis Impact hyper-armor (no air invulnerability, resists interruption, takes damage & can die)
- **What to do:** Turn `F7` OFF (active) and `F8` OFF. Trigger `Q` right as a monster swings so the enemy attack connects while the Lancer is **airborne** AND in a second test during the **landing/hold**. Repeat at low HP (`F3` HP ~10).
- **What should happen:** Enemy attack **hits and deals damage** even while airborne (old air-evade immunity is gone), **does NOT interrupt or knock back** the jump or slam, landing AoE damage still fires normally, and lethal damage kills the hero mid-move.
- **What counts as a fail:** Hero evades/ignores hits while airborne; enemy hit cancels Aegis Impact into hurt/stagger; or lethal hit does not kill the hero.

---

## 5. Q Speed: Combo (`1.00×`) vs No-Combo (`0.70×`) — Both Classes

### [ ] PT-11 · Lancer Q (`Aegis Impact`) — fast after 3-hit basic combo vs ~30% slower otherwise
- **What to do:** Press `2` (Lancer), `F7` (passive).
  1. **No-combo baseline:** Stand in front of a cultist without attacking and press `Q`. Observe jump + slam speed (~`1.26 s` total, impact ~`0.74 s`). Wait for 5 s CD.
  2. **Combo-boosted:** Land all **3 basic `LMB` thrusts** on the cultist (`jab1 → jab2 → jab3`), then immediately press `Q`. Observe speed (~`0.88 s` total, impact ~`0.52 s`).
  3. **Whiff test:** Step away from the monster, whiff 3 `LMB` thrusts into empty air, then press `Q`.
  4. **Expiry & class-switch test:** Land 3 `LMB` thrusts, wait until the combo grace window expires (~2 s), then press `Q`; also test landing 3 thrusts, switching `3 → 2`, then pressing `Q`.
- **What should happen:** Post-3-hit `Q` is **clearly snappier (normal speed)** than raw `Q` (**~30% slower**). Both speeds travel the **same forward distance (~0.68 m)** and sync hit/shockwave/sound to the actual landing frame (no mid-air stop or premature cancel on slow Q!). Whiffing 3 swings, letting the window expire, or switching class gives the **slower** Q.
- **What counts as a fail:** Both casts run at the same speed; whiffed basic attacks grant fast Q; slow Q stops moving mid-air or lets you dash-cancel before the shield lands; or damage/golden ring fires before or after the shield actually lands.

### [ ] PT-12 · Swordsman Q (`Crosscut`) — fast after 3-hit basic combo vs ~30% slower otherwise
- **What to do:** Press `3` (Swordsman), `F7` (passive).
  1. **No-combo baseline:** Press `Q` cold in front of a cultist (~`0.86 s` total, 2 hits at ~`0.29 s` & `0.43 s`). Wait 4 s CD.
  2. **Combo-boosted (after 3rd cut):** Land 3 `LMB` cuts on the cultist, then press `Q` (~`0.60 s` total, 2 hits at ~`0.20 s` & `0.30 s`).
  3. **Combo-boosted (after 4th cut):** Land all 4 `LMB` cuts on the cultist, then immediately press `Q`.
  4. **Whiff & Rush test:** Whiff 3 `LMB` cuts into air → press `Q`. Also use `E` Rush on enemies without basic hits → press `Q`.
- **What should happen:** `Q` plays at normal fast speed after landing 3 (or 4) basic cuts, and **~30% slower** otherwise. Both diagonal slashes, VFX, trails, and damage popups stay tightly synced at both speeds, with the same `~0.24 m` forward step. Whiffing basic attacks or only hitting with `E` Rush does **not** unlock fast Q.
- **What counts as a fail:** No speed difference; slow Q triggers damage/VFX at the fast timestamps (out of sync with the blades); whiffing or using Rush unlocks fast Q; or fast Q fails to unlock after 3 landed cuts.

---

## 6. Combat Stance Ending 5 s After Last Attack or Hit Taken

### [ ] PT-13 · 5 s countdown after last attack (standing & moving, all classes)
- **What to do:** Use a stopwatch (phone or PC clock). Press `F7` (passive). Test on **Lancer (`2`)**, **Swordsman (`3`)**, and **Fists (`1`)**:
  1. Press `LMB` once (or `Q`/`E`), then release all keys and start timing the moment the attack finishes.
  2. Repeat while jogging around with `WASD` during the 5 seconds (do not attack).
- **What should happen:** Hero remains in combat stance (weapon drawn / fist guard up) for **~5.0 seconds** after the last attack, then smoothly fades back to calm idle/run and sheaths the pike/sword onto the back (around the 5 s mark — noticeably longer than the old 4 s).
- **What counts as a fail:** Hero sheaths noticeably early (e.g., ~4 s or immediately) or stays permanently stuck in combat stance past ~6 s; or jogging cancels/freezes the countdown indefinitely.

### [ ] PT-14 · Timer reset on attack and on hit taken
- **What to do:** Turn `F7` OFF (active) and `F8` ON (optional, just to avoid dying).
  1. Attack once, wait ~3.5 s, then attack once more and start the stopwatch again.
  2. Stand in calm idle, let a cultist hit you (do NOT attack back), pull away safely with `WASD`, and start the stopwatch from the hit taken.
  3. Repeat by attacking once, waiting ~3.5 s, then letting a cultist hit you at ~3.5 s and pulling away.
- **What should happen:** Every new attack or incoming hit resets the timer to a **fresh ~5.0 s** from that last attack or hit taken, after which the hero relaxes and sheaths cleanly.
- **What counts as a fail:** Taking a hit does not enter/reset combat stance; timer expires ~5 s after the *first* attack instead of the *last* hit taken; or hero never leaves combat stance after taking a hit.

---

## 7. No Pause on Kills Anywhere (Arena Included)

### [ ] PT-15 · Single-enemy kill & multi-enemy kill in Arena (no death slow-mo / pause)
- **What to do:** Stay in the **Arena**. Use `F3` to lower enemy HP (e.g., to `20–30`) so kills are fast, or fight normally to lethal HP.
  1. Kill a single cultist with **Fists (`1`)**, **Lancer (`2`)**, and **Swordsman (`3`)** using basic attacks while immediately holding `WASD` or chaining into another swing/roll.
  2. Spawn 3–4 low-HP cultists (`T`) and kill **all of them at once** with **Swordsman `E` Rush** and again with **Lancer `Q` Aegis Impact**.
- **What should happen:** Enemies die, play their death animation/SFX, and vanish cleanly with **ZERO death slow-motion (`0.35×`) and ZERO game pause/hitch** on the killing blow. Movement, camera, other monsters, and follow-up inputs continue seamlessly at normal speed. *(Note: a tiny ~30–100 ms normal impact hit-stop on the blow itself is separate from the old ~0.45 s slow-motion death freeze.)*
- **What counts as a fail:** The arena visibly drops into slow-motion (~0.4–0.5 s drag) or freezes when a monster dies, on either single kills or multi-kills.

### [ ] PT-16 · Crossing check (if testing `--crossing`)
- **What to do:** Launch `run_game.bat -- --crossing` (optional quick pass once Arena is clear) and kill 1–2 enemies in the Crossing trial.
- **What should happen:** No death slow-motion or pause on kills in Crossing either.
- **What counts as a fail:** Kill slow-motion still triggers in Crossing.

---

## 8. WASD-Only Facing (Mouse Aims Nothing) + Switch Back to Mouse Facing

### [ ] PT-17 · WASD-only mode: mouse cursor aims nothing across all actions
- **What to do:** Confirm WASD-only facing is active (default or toggle ON). Test on **Fists (`1`)**, **Lancer (`2`)**, and **Swordsman (`3`)** with `F2` ON (green arrow = facing):
  1. Tap `W` (face up-screen), then move the mouse cursor **straight behind** you (down-screen) or directly onto an enemy behind you. Press `LMB`, `Q`, `E`, `R`, `RMB` (block on Lancer), and `Space` (roll / Lancer backstep).
  2. Repeat across **all 8 WASD directions** (`W, WD, D, SD, S, SA, A, WA`) while sweeping the mouse in circles on the opposite side of the screen.
  3. Stand completely still (no WASD held), move the mouse around, and press `LMB` / `Q` / `E` / `RMB`.
- **What should happen:** Every attack, combo chain, Rush (`E`), Aegis Impact (`Q`), Crosscut (`Q`), Spin (`R`), shield block (`RMB`), and dodge/backstep (`Space`) fires strictly along the **WASD direction** (or **last valid WASD facing** when standing still). The mouse cursor aims **nothing** — moving the cursor never turns the hero or bends attacks/skills toward the pointer.
- **What counts as a fail:** Any action (especially LMB aim-assist/turn, RMB block turn, Lancer backstep, E Rush, or Q) snaps or rotates toward the mouse cursor while WASD-only facing is enabled.

### [ ] PT-18 · Switch back to Mouse Facing & toggle round-trip
- **What to do:** Locate the facing-mode switch (F3 / F1 / Controls menu / keybind introduced in the PR) and switch to **Mouse Facing**.
  1. Stand still, move the cursor to 4 different directions around the hero, and test `LMB`, `RMB` block, `Q`, `E`, and Lancer `Space` backstep.
  2. Switch back to **WASD-only facing** and repeat the behind-the-back cursor test from PT-17.
- **What should happen:** In Mouse Facing mode, attacks, blocks, and skills aim smoothly toward the mouse cursor again (normal legacy/mouse-aim behavior). Switching back to WASD-only immediately restores pure WASD facing with zero stuck aim direction.
- **What counts as a fail:** Toggle does nothing, only switches some actions (e.g., LMB switches but E/Q/RMB stays stuck), requires a restart to take effect, or breaks facing after toggling back and forth.

---

## 9. Pike Rear End Not Passing Through Hip or Legs (`2` — Lancer)

### [ ] PT-19 · Close-zoom 360° visual inspection across all Lancer animations
- **What to do:** Press `2` (Lancer) and `F7` (passive). Zoom in close with `Mouse Wheel` (`4.0–5.0 m` ortho height). For each animation below, trigger it facing **at least 3 angles** (right/down-right so the hero's right hip & rear pike shaft face the camera, plus down-left and up-right):
  1. **Calm idle & out-of-combat run** (pike sheathed on back).
  2. **Combat idle (`knight_ready`) & combat run (`knight_run`)**.
  3. **3-hit basic combo (`LMB × 3`)** — watch wind-up retraction and full extension.
  4. **Held shield block (`RMB`) & backstep (`Space`)**.
  5. **Lancer `E` Rush** — charge stride, contact plant, and all 3 thrusts.
  6. **Lancer `Q` Aegis Impact** *(highest risk!)* — watch closely at **takeoff crouch (gather)** and **shield-slam deep crouch/hold** at both fast and slow speeds.
- **What should happen:** The pike's rear wooden shaft and butt cap remain **visibly outside the hero's right hip, thigh, calf, and torso** throughout every frame of every animation (no dark wood shaft or pommel poking out the left/back side of the legs or cutting through the hip/surcoat). When sheathed on the back, the butt clears the floor.
- **What counts as a fail:** The rear shaft or butt visibly intersects/passes through the hero's hip, thigh, knee, boot, or torso in any move — especially during Aegis Impact's deep crouch, basic thrust wind-up, Rush contact thrusts, or stowed-to-drawn transition.

---

## Playtest Result Summary (Fill In During Testing)

| Area | Checks | Result (PASS / FAIL) | Notes / Clip Timestamps |
| --- | --- | --- | --- |
| 1. Fists reach | PT-01, PT-02 | | |
| 2. Lancer E Rush | PT-03 – PT-05 | | |
| 3. Swordsman E Rush | PT-06, PT-07 | | |
| 4. Lancer Q Aegis Impact | PT-08 – PT-10 | | |
| 5. Q Combo vs No-Combo Speed | PT-11, PT-12 | | |
| 6. 5 s Combat Stance Timeout | PT-13, PT-14 | | |
| 7. No Pause on Kills | PT-15, PT-16 | | |
| 8. WASD-Only Facing + Switch | PT-17, PT-18 | | |
| 9. Pike Rear End Clearance | PT-19 | | |
