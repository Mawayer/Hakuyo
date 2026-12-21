# Shiori Follow & Wall-Handling Fix Plan

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-21
- **Files inspected on `main`:**
  - `scripts/actors/shiori_companion.gd` (`760` lines)
  - `config/shiori.cfg` (`54` lines)
  - `scripts/core/arena.gd` (`clamp_to_floor`, `L108–110`)
  - `config/tuning.tres` (`arena_half_extent = 4.5`, `L14` — `9.0 × 9.0 m` default arena)
  - `scripts/actors/hero.gd` (`in_combat` `L487–488`, `forward` `L504–505`)
  - `tools/shiori_check.gd` (`L102–168`, `L375–418`)
  - `Deliverables/design/shiori-follower/design.md` (§1 Follow Behaviour & Positioning, `L22–43`)
- **Status:** Design/QA fix spec — **no game code changed, no `git` run.**
- **Overlap note:** `AGENT_NOTES.md` shows `claude/shiori-polish` started `2026-12-21 16:40` (from `98dd99f`) for Astra pack 33 (heal leaf motes, Spirit-0 float-and-fade exit, off-screen speech line). Coordinate before editing `shiori_companion.gd` in parallel.
- **Unchanged (locked):** **Healing rules stay completely untouched** — Tide Mend **`+12%` max HP every `3.0 s`** under `70%` HP (`0.65 s` cast, CD starts at cast begin), Emergency Mend **`+40%` max HP** at `<= 35%` HP on a **`20.0 s` CD** (`0.45 s` cast, pre-empts Tide Mend & Purify), Purify Cleanse (`6.0 s` CD), Spirit Knit (`+18%` self at `< 60%` Spirit, `6.0 s` CD), and `10.0 m` cast range.

---

## 1. Root Causes (File & Line)

### A. Why she moves *away* from the hero when he walks toward her

1. **Direct back-pedal steering whenever `dist < min_d` (`shiori_companion.gd:309–311`, `config/shiori.cfg:6, 8`):**
   ```gdscript
   elif dist < min_d:
       var away_h := -to_hero.normalized() if dist > 0.05 else back_dir
       steer += away_h * 1.1
   ```
   - Out of combat `follow_min = 2.4 m` (`config/shiori.cfg:6`); in combat `combat_min = 4.2 m` (`config/shiori.cfg:8`).
   - There is **no check for whether the hero is approaching**, and **no sideways/orbiting yield**. She literally runs straight away along `-to_hero` at `2.4 m/s` OOC (faster than the hero's `2.1 m/s` combat walk) or `3.2 m/s` in combat — so the player can chase her across the entire room and never reach her.
2. **Combat stance inflates the push-away zone to nearly the full arena radius (`shiori_companion.gd:239–246, 274–275`, `config/shiori.cfg:8–9`, `config/tuning.tres:14`):**
   - `_in_combat()` (`L239–246`) returns `true` whenever *any* monster is in combat **or** `hero.in_combat()` (`hero.gd:487–488`, which decays only while idle/moving).
   - That swaps her from `2.4–3.6 m` to **`4.2–5.8 m`**. In the default **`9.0 × 9.0 m`** arena (`arena_half_extent = 4.5` in `config/tuning.tres:14`), the center-to-wall playable radius is **`4.5 - 0.30 = 4.20 m`** — so `combat_min = 4.2 m` is **geometrically impossible** to satisfy without standing pinned against a wall!
   - *(Note: `tools/shiori_check.gd:104, 376, 441, 770, 947` hid this bug by overriding `arena.half_extent_override = 8.0–10.0`.)*
3. **Oversized enemy keep-out compounds the push (`shiori_companion.gd:276, 285–297`, `config/shiori.cfg:10`):**
   - `keepout_radius = 3.4 m` adds radial repulsion (`0.25..1.5`) away from **every** living enemy in combat — even enemies that aren't targeting her or sit on the far side of the hero. Combined with `away_h`, walking past an enemy toward Shiori shoves her backward into the wall at full `speed_combat` (`3.2 m/s`).

### B. Why her follow looks bad (jerky, snaps, freezes in front of the hero)

1. **She ignores her behind-the-hero slot unless `dist > max_d` (`shiori_companion.gd:300–314`):**
   - `slot` (`_hero.global_position + back_dir * pref_r`, `L303`) is only used inside `if dist > max_d:` (`L306–308`).
   - Inside `[min_d, max_d]` OOC (`L312–314`), `steer = Vector3.ZERO` — so if the hero walks around her or turns to face her, she stays parked awkwardly **right in front of him** until he either walks `> 3.6 m` away or trips `< 2.4 m` and starts back-pedaling her.
   - When he stands in place turning to aim, `slot` whips around a `180°` arc with `_hero.forward()`, so the moment `dist > max_d` she suddenly dashes across behind him instead of gliding smoothly.
2. **Binary velocity normalization = zero arrival damping (`shiori_companion.gd:321–322`):**
   ```gdscript
   var want := steer.normalized() * base_speed if steer.length_squared() > 0.01 else Vector3.ZERO
   _move_vel = _move_vel.move_toward(want, 22.0 * delta)
   ```
   - `steer.normalized()` forces **100% top speed** even `0.05 m` outside the deadband, then slams to `0` at `22.0 m/s²` the instant she crosses inside. That produces abrupt start-stop twitching on the follow boundary.
3. **Facing snap at the deadband edge (`shiori_companion.gd:331–333`):**
   - `look_dir` flips between `to_hero` (when `want` is near zero) and `want` (when moving). Combined with the binary velocity jump above, her facing visibly twitches whenever she taps the band boundary.
4. **Animation cutoff reacts to micro-bounces (`shiori_companion.gd:675–677`):**
   - `visual.locomote(pos, ...)` checks `sp < 0.25` with no hysteresis/arrival taper, snapping between `idle_float` and `glide_follow` during boundary oscillation.

### C. Why she gets stuck at the edge of the map / corners

1. **Pure normal push straight into the wall (`shiori_companion.gd:290–297, 309–311, 336–354, 537–541`):**
   - `away_h` (`L310`), enemy `repulse` (`L290–297`), `_hazard_avoidance()` (`L336–354`), and `receive_hit()`'s evade step (`L537–541`) all push purely **radially away** from the hero/enemy/ring with **zero wall-normal projection or tangent sliding**.
   - When Shiori is near a wall and the hero walks straight toward her, `away_h` points **straight into the wall normal**. `move_and_slide()` (`L221`) strips the normal component, leaving `~0` tangential velocity — pinning her flat to the edge.
2. **Hard `clamp_to_floor()` wipes velocity context & locks corners (`shiori_companion.gd:222–226, 304–305`, `scripts/core/arena.gd:108–110`):**
   - `clamp_to_floor(p, RADIUS)` independently clamps `x` and `z` to `±(half_extent - RADIUS)` with **no slide redirection**. In a corner (`|x| == lim` AND `|z| == lim`), any outward `away_h` or `repulse` holds her pinned indefinitely.
   - `L304–305` clamps `slot` right onto the wall behind the hero (`RADIUS + 0.15`) whenever the hero stands near an edge facing inward — putting her target literally against the boundary.
3. **Stuck-blink cannot fire when pinned by the hero or in combat (`shiori_companion.gd:325–328`):**
   ```gdscript
   if not in_c and dist > max_d + 0.8 and _move_vel.length() > 0.5 and get_real_velocity().length() < 0.2:
       _stuck_t += delta
   ```
   - Because it requires **`not in_c`** AND **`dist > max_d + 0.8`**, getting pinned against a wall while the hero stands close (`dist < min_d`) or during combat resets `_stuck_t` to `0.0` forever — she can never escape.
4. **Spirit-blink lands blindly behind the hero (`shiori_companion.gd:373–385`):**
   - `_spirit_blink()` checks only `-_hero.forward() * blink_behind_dist`, then clamps straight onto the wall. If the hero has his back to a wall, she blinks directly onto the edge behind him.

---

## 2. How She Should Behave Instead

1. **Stay gently `2–3 m` behind the hero (`~2.5 m` ideal, soft slot follow):**
   - Both OOC and in combat, anchor to a calm trailing slot **`2.5 m` behind** the hero's smoothed facing direction (using the hero's **movement direction** while moving, and **holding** her last angle while he merely stands still or swings/aims in place so she doesn't whip around him).
   - Gentle arrival deceleration as she nears the slot — no sudden sprint-stop jitter.
   - Inside a small hysteresis deadband (`~0.35 m` around the slot, when the hero is idle and no enemy/hazard is right on top of her), hover peacefully and face the hero.
2. **Never back away from the hero:**
   - Walking *toward* Shiori must **never** cause her to retreat away from him.
   - If the hero walks up to or straight past her, she either **holds still** (passing harmlessly through her, since `collision_layer = 0`), or **steps lightly sideways** (`0.5–1.0 m` perpendicular to his path) to clear his view while curving back to his new rear slot once he moves past.
   - No `dist < min_d -> away_h` push ever.
3. **Slide cleanly along walls & never pin herself at an edge or corner:**
   - Before steering toward any repulsion or slot target, project/bias movement **along the wall tangent** whenever within `wall_margin` (`~1.0 m`) of an arena wall or physics-layer-1 blocker, picking the tangent side **closer to open floor / perpendicular to the hero** (away from corners).
   - Never place her desired follow `slot` pinned on a wall right behind an edge-hugging hero — if the rear spot is blocked by a wall (`clamp_to_floor` shortened it by `> 0.6 m`), swing the slot **sideways (`±70°–90°` along the wall)** inside open floor space.
   - Keep enemy keep-out gentle, **wall-aware**, and only for threats that are genuinely close (`2.8 m` radius, clearing a melee cultist's `1.2 m + 1.1 m` lunge with `0.5 m` margin while fitting inside the `9 × 9 m` default arena) — if an enemy pushes her toward a wall, she **orbits/slides along the wall** toward the hero's flank instead of pressing into the stone.
   - Add corner/wall unstick safety: if her speed stays `< 0.25 m/s` while steering near a wall for `> 0.4 s`, switch immediately to the open-side wall tangent; if truly trapped with blocked LOS or stuck `> 2.0 s`, Spirit-Blink picks the clearest radial candidate around the hero (`180°`, `±120°`, `±90°`, `±45°`).
4. **Healing unchanged:** All four heal/cleanse rules, cast times, cooldowns, ranges (`10.0 m`), and `speed_cast_mult = 0.30` stay exactly as locked.

---

## 3. Concrete Fix & New Values

### A. `config/shiori.cfg` (`[movement]`)

| Key | Old Value | New Value | Why |
| --- | :---: | :---: | --- |
| `follow_min` | `2.4` | **`2.0`** | Matches `2–3 m` target; stops pushing hero early. |
| `follow_max` | `3.6` | **`3.0`** | Tightens OOC leash so she stays inside the `9.4 m` camera & `9 × 9 m` arena. |
| `follow_ideal` *(new)* | *(implicit `3.0`)* | **`2.5`** | Exact midpoint target for soft arrival steering. |
| `slot_deadband` *(new)* | *(hard `min/max`)* | **`0.35`** | Stops jittering when near the ideal slot. |
| `combat_min` | `4.2` | **`2.2`** | Fixes impossible `4.2 m` minimum in `9 × 9 m` arena (`4.20 m` max radius). |
| `combat_max` | `5.8` | **`3.4`** | Keeps her comfortably `2–3 m` behind hero in combat while letting her clear swings. |
| `keepout_radius` | `3.4` | **`2.8`** | Clears melee swipe+lunge (`2.3 m`) + `0.5 m` margin without wall-pinning in `9 × 9 m`. |
| `enemy_soft_sep` | `0.55` | **`0.55`** | Unchanged (contact separation). |
| `wall_margin` *(new)* | *(none)* | **`1.0`** | Distance from wall/edge where tangent steering & slot swinging activate. |
| `arrive_radius` *(new)* | *(none)* | **`1.6`** | Linearly damps speed down to `0` as she arrives at her slot (no snappy stop). |
| `accel` *(new)* | *(hard `22.0`)* | **`12.0`** | Softer floating glide acceleration/deceleration. |
| `hero_yield_dist` *(new)* | *(none)* | **`1.1`** | Sideways step only when hero walks very close head-on (never backward!). |
| `speed_idle` | `2.4` | **`2.4`** | Unchanged (matches hero `2.1 m/s` + margin). |
| `speed_combat` | `3.2` | **`3.0`** | Calm kite speed without frantic darting. |
| `speed_catchup` | `4.8` | **`4.8`** | Unchanged. |
| `speed_cast_mult` | `0.30` | **`0.30`** | Unchanged. |
| `catchup_dist` | `7.5` | **`6.5`** | Smoothly accelerates a bit earlier when trailing far behind. |
| `blink_dist_ooc` | `12.0` | **`12.0`** | Unchanged. |
| `blink_dist_combat` | `13.5` | **`13.5`** | Unchanged (LOS-gated per PR #64). |
| `blink_behind_dist` | `3.0` | **`2.5`** | Matches new `follow_ideal`. |
| `stuck_blink_time` | `2.0` | **`2.0`** | Unchanged (just fix the trigger condition in code). |
| `dash_chase_delay` | `0.25` | **`0.25`** | Unchanged. |

*(All `[healing]` and `[defense]` sections stay byte-for-byte unchanged.)*

### B. `scripts/actors/shiori_companion.gd` Changes

1. **Delete backward push from the hero (`L309–311`):**
   - Replace `elif dist < min_d: steer += away_h * 1.1` with **no radial push away from the hero**.
   - Optionally, when `dist < hero_yield_dist` (`1.1 m`) **and** the hero is moving toward her (`hero_vel.dot(-to_hero) > 0.4`), add a gentle **lateral** nudge perpendicular to `hero_vel` (choosing whichever side has more clearance from walls/enemies). Never push along `-to_hero`.
2. **Smooth slot-based trailing with stable rear angle (`L249–257, L300–314`):**
   - Track `_trail_dir: Vector3` updated slowly (`lerp`/`slerp`, e.g. `2.5–3.5 rad/s`) **only when the hero is actually translating** (`hero_vel.length() > 0.4`), initialized to `-_hero.forward()`. Standing still and spinning the camera/aim no longer swings Shiori's slot around `180°`.
   - Always steer toward `slot = _hero.global_position + slot_offset` whenever `slot_dist > slot_deadband` (not only when `dist > max_d`).
   - **Wall-safe slot selection (fixes edge pinning behind hero):** If the raw `slot` behind the hero gets pushed inward by `clamp_to_floor` by `> 0.6 m` (or hits a raycast wall on layer `1`), test candidate angles `[0°, +65°, -65°, +95°, -95°, +125°, -125°]` around `_trail_dir` at radius `pref_r` and pick the first valid slot `>= wall_margin * 0.7` clear of walls and farthest from active enemies.
3. **Arrival damping instead of binary normalization (`L321–322`):**
   - Compute `desired_speed`:
     - If hazard/enemy repulsion dominates, use full `base_speed`.
     - If moving purely to her slot, scale smoothly: `speed = base_speed * clampf((slot_dist - slot_deadband) / arrive_radius, 0.0, 1.0)`.
   - Blend `_move_vel = _move_vel.move_toward(want, accel * delta)` (`accel = 12.0`).
   - In `_update_visual()` (`L675–677`), apply light hysteresis (enter glide at `sp > 0.35`, return to idle at `sp < 0.15`) so she stops flickering between `idle_float` and `glide_follow`.
4. **Wall-aware tangent deflection for all steering (`_apply_wall_slide()`, called before `L321`):**
   - Detect nearby walls two ways:
     1. **Arena boundary normal** when `|p.x| > half_extent - wall_margin` or `|p.z| > half_extent - wall_margin` (works even without collision hits).
     2. **Physics wall hit normal** from `get_slide_collision()` (for Dungeon 1 pillars/corridors).
   - Whenever `steer.dot(wall_inward_normal) < 0.0` (trying to push *into* a wall):
     - Strip the outward-into-wall component: `t = steer - steer.project(n)`.
     - If `t.length() < 0.35 * steer.length()` (nearly perpendicular push into a wall or corner), inject a tangent vector along the wall pointing **away from the nearest corner / toward the open center** (or perpendicular to `to_hero`, preferring open floor).
   - Use the same wall-tangent check on `repulse` (`L290–297`), `_hazard_avoidance()` (`L336–354`), and `receive_hit()`'s evade step (`L537–541`) so neither enemies, rings, nor hit-flinches ever pin her into a corner.
   - *(Optional minor helper: in `arena.gd` / `shiori_companion.gd`, `clamp_to_floor` remains as the final safety net, never as the steering solver.)*
5. **Fix stuck detection & multi-angle Spirit-blink (`L325–328, L367–391`):**
   - Run stuck detection **whenever** `want.length() > 0.4` and `get_real_velocity().length() < 0.2`, regardless of `in_c` or `dist > max_d + 0.8` — but only increment `_stuck_t` when she is trying to reach her slot (`slot_dist > slot_deadband + 0.5`) so peacefully hovering never blinks her.
   - In `_spirit_blink()`, test candidate angles around `_trail_dir` (`[0°, +60°, -60°, +100°, -100°, 180°]`) at `blink_behind_dist = 2.5 m`, rejecting candidates closer than `0.8 m` to a wall (via `clamp_to_floor` delta + layer-1 raycast) or `1.2 m` to an enemy, falling back to `clamp_to_floor` only if every angle is blocked.
6. **Smoother facing (`L331–333`):**
   - Face `to_hero` whenever `slot_dist < 1.0` or `_move_vel.length() < 0.6` or `state == State.CASTING`; otherwise blend smoothly toward `_move_vel` at `deg_to_rad(360.0) * delta` (calmer than `540°/s`).

*(Also update `Deliverables/design/shiori-follower/design.md` §1 table when this fix is accepted so design and code stay matched.)*

---

## 4. Test Checks to Add / Update (`tools/shiori_check.gd`)

### Existing checks affected
- **`tools/shiori_check.gd:122–123` (OOC follow band):** Still passes cleanly — update message wording from `2.4-3.6 m` to `2.0-3.0 m` and tighten range check to `d_ooc >= 1.9 and d_ooc <= 3.2`.
- **`tools/shiori_check.gd:146` (Enemy keep-out):** Currently checks `d_enemy >= 3.0` (`target >= 3.4 m`). Update to match the new `keepout_radius = 2.8` (e.g., `d_enemy >= 2.5`, target `2.8 m`), confirming she clears melee swipe+lunge (`2.3 m`) without breaking `9 × 9 m` arena ergonomics.

### New automated checks to add (in default **`9 × 9 m`** arena `half_extent = 4.5` — no `half_extent_override` cheat!)
1. **Hero walks directly toward Shiori — never backs away:**
   - Place hero at `(0, 0, -2.5)` and Shiori at `(0, 0, 0.0)` (both OOC and with an active passive combat threat at `(3.5, 0, -2.5)`).
   - Move hero straight toward `(0, 0, 0.0)` at `2.1 m/s` for `1.5 s`.
   - **Assert:** Shiori's `z` coordinate does **not** retreat away from the hero by `> 0.35 m` (`max_retreat <= 0.35 m`), and she settles behind his new facing within `[1.8, 3.2] m` once he passes.
2. **Hero approaches Shiori backed against an arena wall — slides, never pinned:**
   - Place Shiori near the `+Z` wall at `(0, 0, 4.0)` and hero at `(0, 0, 1.8)` walking straight toward `(0, 0, 4.0)` for `2.0 s`.
   - **Assert:** Shiori leaves the wall centerline (lateral `|x| >= 0.8 m`), is **not** pinned at `(0, 0, 4.2)` with near-zero velocity, and ends behind/flanking the hero inside `[1.8, 3.4] m`.
3. **Corner escape (hero + enemy pressure into corner):**
   - Place Shiori in the `(+4.0, 0, +4.0)` corner, hero at `(2.4, 0, 2.4)` facing `(1, 0, 1)`, and an enemy at `(1.5, 0, 3.2)` in combat.
   - Tick `2.5 s`.
   - **Assert:** Shiori escapes the corner (`distance_to(corner) >= 1.2 m`), never gets stuck at `(|x| >= 4.15, |z| >= 4.15)`, and stays inside floor bounds (`<= 4.20 m`).
4. **Hero turns in place — Shiori doesn't whip `180°` around him:**
   - Hero stands still at `(0, 0, 0)`, Shiori settled at `~2.5 m` behind him. Rotate `hero.facing_yaw` by `PI` and tick `1.5 s`.
   - **Assert:** Shiori stays calmly nearby (total displacement `< 0.6 m`) rather than sprinting a `5 m` semicircle through the hero.
5. **Default `9 × 9 m` arena combat follow:**
   - Keep `half_extent = 4.5` (`arena_half_extent_override = 0.0`). Put hero at `(0, 0, 0)` and passive enemy at `(0, 0, -2.0)` in combat. Tick `2.5 s`.
   - **Assert:** Shiori settles inside `[2.0, 3.4] m` of the hero and is **not** pressed flat against the `±4.2 m` wall (margin `>= 0.25 m` or cleanly flanking along the edge).
6. **Spirit-blink avoids wall when hero backs up to an edge:**
   - Hero at `(0, 0, 3.8)` facing `-Z` (back against `+Z` wall), Shiori far away (LOS blocked). Trigger `_spirit_blink()`.
   - **Assert:** Shiori blinks to an open flank spot (`|p.z| <= 3.6` or `|p.x| >= 1.5`), **not** wedged at `(0, 0, 4.2)` behind the hero's back.
7. **Smooth arrival (no boundary jitter):**
   - Hero walks `5 m` straight then stops for `2.0 s`.
   - **Assert:** Shiori settles into `[2.0, 3.0] m` behind the hero, her final speed is `< 0.1 m/s`, and during the last `1.0 s` her direction flips `0` times (zero ping-pong oscillation).
8. **Regression gate — healing contract untouched:**
   - Existing `_healing_and_cleanse_tests()` still passes identically (`+12% / 3.0 s` under `70%`, `+40% / 20.0 s` at `<= 35%`, Purify Cleanse, Spirit Knit).
