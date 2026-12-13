# Playtest Fixes — Design & Implementation Specification (Items 1–9)

> **Design only.** No game code, config, or assets were modified; Godot was not launched; zero Meshy or Nano Banana credits were spent.
>
> **Sources audited:** `scripts/actors/hero.gd`, `scripts/actors/character_visual.gd`, `scripts/actors/monster.gd`, `scripts/actors/hit_info.gd`, `scripts/actors/hitbox.gd`, `scripts/actors/hitbox_debug.gd`, `scripts/core/combat_tuning.gd`, `scripts/core/fx.gd`, `scripts/core/game.gd`, `scripts/ui/hud.gd`, `scripts/ui/movement_lab.gd`, `scripts/core/autotest.gd`, `scripts/core/qa_run.gd`, `tools/pose_baker.gd`, `config/assets.cfg`, `config/hero_moves.cfg`, `config/tuning.tres`, `scenes/main.tscn`, `scenes/hero.tscn`, `docs/QA_REPORT.md`, `references/hero_front.jpeg`, `references/hero_back.jpeg`, `references/monster_front.jpeg`, `AntigravityInbox/04_decisions.md` (`D1–D13` on `main`; `D81` & `D82` on `Hakuyo-wt/open-questions`), and `AntigravityInbox/08_combat_gap_audit.md`.
>
> **Key decision context:**
> - **`Decided (Lior, Dec 13, D81)`:** The combat arena (`scenes/main.tscn`) stays permanently in the game for all combat testing and remains **fully armed** (fists, sword, and shield all testable).
> - **`Decided (Lior, Dec 13, D82)`:** In story progression, the hero starts with **fists only**, earns the **sword** when restoring Pine Shore Shrine (3rd story quest), and receives the **shield** from Shiori at the Tide Cave shrine before the Dungeon 1 boss.

---

## Item 1 — Sword Pose (Combat Idle & Combat Walk)

### How It Works Now
- **Files & nodes:** `Hero` (`scripts/actors/hero.gd`) → child `Visual` (`scripts/actors/character_visual.gd`) → `AnimationTree` (`AnimTree`) and `Skeleton3D`.
- `CombatTuning.hero_combat_idle_clip` (`scripts/core/combat_tuning.gd:48`) defaults to `"idle_stance"` (a Meshy text-to-motion clip inside `assets/characters/hero/hero.glb`).
- In `CharacterVisual._build_tree()` (`character_visual.gd:568–600`):
  - Locomotion blend point `0` (`_idle_node`) blends `calm` (`idle_calm`) ↔ `combat` (`idle_stance`) via `parameters/loco/idle/mix/blend_amount`.
  - An upper-body overlay (`_upper_anim` = `idle_stance`, filtered to `UPPER_BODY_BONES`: `Spine01`, `Spine`, `neck`, `Head`, `LeftShoulder..LeftHand`, `RightShoulder..RightHand`) blends onto walking/running legs via `parameters/upper_blend/blend_amount = _idle_mix`.
- `Hero.enter_combat()` (`hero.gd:212–215`) sets `combat_time = 4.0`, fades `_idle_mix` to `1.0` over `idle_fade_time = 0.25 s`, and reparents `weapon_prop` (`sword.glb`, `size = 0.62 m`) from `Skeleton3D/Sheath_prop_sword` (`Spine`) to `Skeleton3D/Attach_prop_sword` (`RightHand`, `offset_position = Vector3(0, 0.06, 0.02)`, `offset_rotation_deg = Vector3(0, 0, 90)` in `config/assets.cfg:120–123`).
- `autotest.gd:931–948` (#123) asserts that during combat jog, the right hand stays forward (`-hand.z > 0.08 m` in hero local space).

### What Is Wrong
- Because `idle_stance` drives **both** standing combat idle and the upper body of combat walk/jog, its low/dropped right wrist makes the sword point downward toward the floor in both states.
- **Unconfirmed:** The exact numeric blade direction vector of `idle_stance` at `t = 0` could not be measured without running `run_game.bat -- --bake-moves --probe` in Godot; playtest observation confirms the downward angle.

### Target Behavior
- Replace the Meshy `"idle_stance"` combat idle with a dedicated, hand-baked looping clip **`combat_idle`** authored in `config/hero_moves.cfg` and baked into `assets/characters/hero/moves.res` via `tools/pose_baker.gd`.
- **Target Pose (Hero Actor Space: `+x` right, `+y` up, `+z` forward; right shoulder at `(0.13, 0.67, 0.04)`, arm reach `0.27 m`, head starts at `y = 0.78 m`):**
  - **Right hand (`hand`):** `Vector3(0.28, 0.51, 0.13)` — held out to the right side and slightly forward (`z = 0.13 m > 0.08 m` keeps autotest #123 comfortably green; `y = 0.51 m < 0.62 m` stays clear of the chibi head).
  - **Right elbow hint (`elbow`):** `Vector3(0.88, -0.45, -0.18)` — natural relaxed bend outward, zero torso clip.
  - **Sword blade angle (`blade`):** `Vector3(0.82, 0.16, 0.55).normalized()` — held **out to the right-forward side** (`~34°` forward of pure right, **`+9°` upward pitch** so the blade tip clears the floor and reads cleanly from the `-30°` orthographic camera without ever drooping down).
  - **Cutting edge (`edge`):** `Vector3(-0.55, 0.0, 0.83).normalized()` — edge angled forward-left, ready to initiate Hit 1.
  - **Left shield (`shield` / `face`):** `Vector3(-0.18, 0.52, 0.17)`, `face = Vector3(-0.28, 0.06, 0.96).normalized()` — buckler held steady on the left-front guard (hand behind shield per Item 3).
  - **Torso & breathing loop (`1.80 s` linear loop, 3 keys `t = 0.0 / 0.90 / 1.80`):**
    - `t = 0.0` & `1.80`: `twist = -10.0°` (right shoulder slightly back in a classic guard), `lean = 4.0°`, `drop = 0.015 m`, `hand.y = 0.51 m`, `blade.y = 0.16`.
    - `t = 0.90`: `drop = 0.030 m`, `hand.y = 0.495 m`, `blade.y = 0.13` (subtle `1.5 cm` breath).
- **Combat Walk / Jog Blend:**
  - Keep `CharacterVisual`'s `upper_blend` layer (`_upper_anim = "combat_idle"`) blended by `_idle_mix` so legs play the synced walk/run gait while the upper body holds the side-held sword pose.
  - Because `combat_idle` already includes a light `4.0°` forward `lean` and a `z = +0.13 m` hand position, transitioning between standing combat idle and combat walk/jog produces zero arm pop and keeps the sword stably held out to the side.
- **State Blends:**
  - Calm ↔ Combat (`MOVE`): existing `_idle_mix` ramp over `idle_fade_time = 0.25 s`; `weapon_drawn` flips at `idle_mix() < 0.5` (`hero.gd:230`).
  - Combat Idle/Walk → Attack / Block / Dash: existing pose-snapshot slerp (`_begin_pose_blend(0.08)` in `character_visual.gd:198–225`). Setting `[settings] base_clip` (or `t = 0.0` of Hit 1) to `combat_idle` ensures attacks leave directly from the side-held guard with zero downward dip.

### Exact Changes for the Coder
1. **`config/hero_moves.cfg`:** Add `[move_combat_idle]` with the 3-key `1.80 s` breathing pose above (`feet` empty so feet stay planted; `tools/pose_baker.gd` sets `anim.loop_mode = Animation.LOOP_LINEAR` when a section sets `loop=true`).
2. **`tools/pose_baker.gd`:** Read optional `var loop: bool = cfg.get_value(section, "loop", false)` in `_run()` and pass it to `_bake()` to set `anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE`. Support baking `move_combat_idle` first (or capturing its `t = 0.0` pose) so subsequent `move_sword_cut*` sections can use `combat_idle` as their base pose.
3. **`config/tuning.tres` & `scripts/core/combat_tuning.gd:48`:** Set `hero_combat_idle_clip = "combat_idle"`.
4. **`config/assets.cfg`:** No clip entry change required (`moves.res` merges into `AnimationPlayer` via `_merge_extra_anims()` at `character_visual.gd:541`, and `set_combat_idle_clip()` already sets `LOOP_LINEAR` and strips root motion). Re-run `--bake-moves`, `--pose-shots`, and `--autotest`.

---

## Item 2 — Sword Slashes (Full Redesign From Scratch)

### How It Works Now
- **Files & nodes:** Key poses in `config/hero_moves.cfg` (`[move_sword_cut1]`, `[move_sword_cut2]`, `[move_sword_cut3]`), baked by `tools/pose_baker.gd` into `assets/characters/hero/moves.res`, referenced by `config/assets.cfg:41–43` (`sw_cut1`, `sw_cut2`, `sw_cut3`), driven by `Hero._start_attack()` / `_tick_attack()` (`hero.gd:383–410, 444–481`).
- Hit detection (`hero.gd:574–615`): `Hero._sweep_blade()` sweeps the actual 3D sword segment `visual.blade_world()` against `Monster.hurt_capsule()` during `[hit_start, hit_end]`.
- Slash trail (`hero.gd:660–672`): `Fx.slash()` draws a crescent mesh using the measured `reach`, `arc_deg`, `arc_center_deg`, `height`, and `sweep` written into `config/assets.cfg` by `run_game.bat -- --measure-hits`.

### What Is Wrong
1. **Every swing starts from a downward base pose:** `hero_moves.cfg:9` uses `base_clip = "idle_stance"` (sword pointing down) and all three cuts begin at `{"t": 0.0}` = `base`. Interpolating from a downward tip up into the wind-up makes slashes visibly scoop upward from below.
2. **Combo chains snap backward through the downward base:** `sw_cut1` ends on the **left** (`hand = (-0.05, 0.49, 0.16)` at `chain = 0.30 s`), yet `sw_cut2` starts at `t = 0.0` = `base` (right side, pointing down) before snapping back left at `t = 0.10 s`.
3. **`sw_cut3` is a narrow vertical chop (`26.9°` arc, `0.68 m` reach) that contradicts `D2`:** `hero_moves.cfg:65–76` raises the hand to `y = 0.83 m` (above head height) and chops straight downward. `Decided (04_decisions D2)` mandates a wide horizontal sweep (`~170°` arc, `0.85 m` lunge) before Phase 3 packs.
4. **Missing `move_cancel` and over-limit finisher hitstop (`G2`, `G4`):** `sw_cut1..3` have no `move_cancel` key in `assets.cfg` (locking movement until `end`), and `sword_hitstop[2] = 0.11 s` exceeds the `0.09 s` limit (`combat_tuning.gd:73`).

### Target Behavior (Redesigned 3-Hit Combo — High-to-Level Clean Arcs, Seamless Flow)
All three cuts keep the blade **at or above chest/waist level throughout the wind-up and active sweep** — never scooping from below the waist — and each hit's `chain` pose flows directly into the next hit's `t = 0.0` start pose.

| Hit | Clip | Start Pose (`t = 0.0`) | Wind-Up Peak | Active Sweep Path (Arc & Direction) | Follow-Through End | Timings (`start / hit_start / impact / hit_end / chain / move_cancel / end`) | Lunge (`dist / time`) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **1** | `sword_cut1` (`sw_cut1`) | Side-held `combat_idle`: `hand (0.28, 0.51, 0.13)`, `blade (0.82, 0.16, 0.55)` | `t = 0.11–0.13`: coil right (`twist -36°`), `hand (0.30, 0.60, 0.02)`, `blade (0.68, 0.36, -0.63)` (**tip high-right-back**, never low) | **Right-High → Left-Level forehand cut (`sweep = +1.0`, target `170°–190°`):** passes `(0.92, 0.18, 0.35)` → `(-0.12, 0.06, 0.99)` → `(-0.92, -0.02, 0.39)` at `y = 0.58 → 0.54` | `t = 0.24–0.32`: **left follow-through** `hand (-0.06, 0.54, 0.20)`, `blade (-0.86, 0.06, -0.50)`, `twist +32°`, `lean +7°`; returns to `combat_idle` by `0.45` | `0.00 / ~0.14 / 0.19 / ~0.23 / 0.30 / 0.40 / 0.45 s` | `0.25 m / 0.10 s` (`D35`) |
| **2** | `sword_cut2` (`sw_cut2`) | **Matches Hit 1 chain pose (left side!):** `hand (-0.06, 0.55, 0.19)`, `blade (-0.84, 0.14, -0.52)`, `twist +30°` | `t = 0.10–0.13`: coil high-left (`twist +40°`), `hand (-0.06, 0.60, 0.13)`, `blade (-0.72, 0.34, -0.60)` (**tip high-left-back**) | **Left-High → Right-Level backhand return (`sweep = -1.0`, target `170°–185°`):** passes `(-0.88, 0.16, 0.44)` → `(0.18, 0.08, 0.98)` → `(0.92, 0.06, 0.38)` at `y = 0.58 → 0.55` | `t = 0.24–0.32`: **right poised follow-through** `hand (0.30, 0.57, 0.07)`, `blade (0.85, 0.20, -0.48)`, `twist -28°`, `lean +6°`; returns to `combat_idle` by `0.45` | `0.00 / ~0.14 / 0.19 / ~0.23 / 0.30 / 0.40 / 0.45 s` | `0.30 m / 0.10 s` (`D35`) |
| **3** | `sword_cut3` (`sw_cut3`, **`D2` wide finisher**) | **Matches Hit 2 chain pose (right side!):** `hand (0.30, 0.57, 0.07)`, `blade (0.85, 0.20, -0.48)`, `twist -28°` | `t = 0.14–0.19`: deep heavy coil right (`twist -52°`, `drop 0.05`, `lean -4°`), `hand (0.30, 0.62, -0.04)`, `blade (0.60, 0.30, -0.74)` (stays below `0.78 m` head!) | **Wide heavy horizontal cleave, Right-High → Full Cross-Left (`sweep = +1.0`, target `170°–195°` per `D2`):** passes `(0.95, 0.12, 0.28)` → `(0.0, 0.0, 1.0)` → `(-0.96, -0.04, 0.26)` with full torso whip `twist -52° → +50°`, `lean +12°` | `t = 0.33–0.44`: **deep left follow-through** `hand (-0.12, 0.50, 0.16)`, `blade (-0.84, -0.06, -0.54)`, `twist +46°`; recovers to `combat_idle` by `0.60` | `0.00 / ~0.21 / 0.26 / ~0.32 / 0.44 / 0.54 / 0.60 s` | `0.85 m / 0.12 s` (`D2`, `D35`) |

- **Combo Chaining:**
  - Press during `[0.00, 0.30]` (buffered `0.25 s`) fires Hit 2 at `t = 0.30 s`; Hero's `0.08 s` pose blend smoothly carries Hit 1's left follow-through into Hit 2's left start with zero dip or reverse motion.
  - Press during Hit 2 fires Hit 3 at `t = 0.30 s` directly from Hit 2's right follow-through into Hit 3's deep right coil.
  - Press after Hit 3 (`t >= 0.44 s`) loops back to Hit 1 (`hero.gd:472`).
  - Holding WASD cancels out of recovery at `move_cancel` (`0.40 / 0.40 / 0.54 s`, `0.10 s` after `chain` per `08_combat_gap_audit.md` `G4` so late clicks with WASD held still chain!).
- **Hitbox & VFX Consistency:**
  - Because `Hero._sweep_blade()` sweeps the actual 3D blade segment during `[hit_start, hit_end]` and `Hero._spawn_slash()` reads the measured `reach`/`arc_deg`/`arc_center_deg`/`height`/`sweep` from `assets.cfg`, **no hitbox sweep math needs to change**.
  - **What MUST move:** Re-bake `moves.res` (`--bake-moves --verify`, ensuring zero `> 70°` per-frame blade flip warnings), re-run `--measure-hits` so `assets.cfg:41–43` receives the exact new `hit_start`, `hit_end`, `reach`, `arc_deg`, `arc_center_deg`, `reach_angle_deg`, `height`, and `sweep`, and update `feet=` step tracks in `hero_moves.cfg` for Hit 3's `0.85 m` lunge so foot slide stays `< 0.15 m`.
  - **Unconfirmed:** Exact measured `reach` and `arc_deg` values will only be known after `--measure-hits` runs in Godot; also check `autotest.gd` `_hitbox_tests` (#73–#96) because `sw_cut3`'s `arc_deg` expands from `26.9°` to `~170°+`, so a side-placed dummy inside `170°` may now be hit (as `D2` intends).

### Exact Changes for the Coder
1. **`config/hero_moves.cfg`:** Rewrite `[move_sword_cut1]`, `[move_sword_cut2]`, `[move_sword_cut3]` (keys + `feet=` tracks matching `0.25 / 0.30 / 0.85 m` lunges) using `combat_idle` as `base_clip` (keeping intermediate arc keys every `~60°` so `_check_flip()` stays `< 70°/frame`).
2. **`assets/characters/hero/moves.res`:** Regenerate with `run_game.bat -- --bake-moves --verify`.
3. **`config/assets.cfg:41–43`:** Update via `run_game.bat -- --measure-hits`, and add `"move_cancel": 0.40 / 0.40 / 0.54` to `sw_cut1..3`.
4. **`config/tuning.tres` & `scripts/core/combat_tuning.gd:70–77`:** Write `sword_*` arrays into `tuning.tres` with `sword_lunge_distance = [0.25, 0.30, 0.85]`, `sword_hitstop = [0.05, 0.06, 0.09]` (`G1`, `G2`, `D2`, `D35`), `sword_knockback = [2.5, 3.0, 7.5]`.
5. **`scripts/core/autotest.gd`:** Confirm `_hitbox_tests` (#73–#96) and add a `move_cancel` + held-WASD combo-chain check (`G4`).

---

## Item 3 — Shield and Hand Placement

### How It Works Now
- **Files & nodes:** `config/assets.cfg:129–139` defines `[prop_buckler]` (`model = "res://assets/props/buckler/buckler.glb"`, `bone = "LeftHand"`, `size = 0.36`, `offset_position = Vector3(0, 0.05, 0)`, `offset_rotation_deg = Vector3(0, -90, 0)`, `shield = true`, `shield_radius = 0.19`).
- `CharacterVisual._attach_props()` (`character_visual.gd:673–706`) creates `Skeleton3D/Attach_prop_buckler` (`BoneAttachment3D` on `LeftHand`) → `holder` (`Node3D`) → `prop` (`buckler.glb`), applying `offset_position * inv` and `offset_rotation_deg` in `LeftHand`'s bone space.
- `CharacterVisual.shield_disc()` (`character_visual.gd:411–415`) and `tools/pose_baker.gd:_measure_props()` (`pose_baker.gd:152–165`) both compute the shield's centre and face normal directly from `_shield_holder.transform`, so changing `offset_position` / `offset_rotation_deg` automatically updates both visuals and hit detection!

### What Is Wrong
- `offset_position = Vector3(0, 0.05, 0)` only shifts the buckler `5 cm` distally along `LeftHand`'s bone axis (`+Y`), with **`0.00 m` offset along the shield's face-normal axis** (perpendicular to the palm/knuckles).
- Because the buckler's centre plane intersects the `LeftHand` bone origin and the chibi hand/fingers extend `~4–6 cm` outward in thickness and width, the left hand/fingers visibly poke through the front dome (or past the edge) of the buckler in idle, walk, and block!
- **Unconfirmed:** Without inspecting `buckler.glb` and `hero.glb`'s `LeftHand` bone axes inside Godot, the exact sign (`+X`, `-X`, `+Z`, or `-Z`) of `LeftHand`'s outward normal after `offset_rotation_deg = Vector3(0, -90, 0)` cannot be verified statically.

### Target Behavior
- The left hand and fingers sit **entirely behind the buckler's rear face** (grasping the back strap), centred behind the `0.36 m` (`0.18 m` visual radius) disc so zero fingers or knuckles protrude through the front face or past the rim in **calm idle** (when shield is shown), **combat idle**, **combat walk/jog**, and **block (`shield_block`)**.
- Keep `bone = "LeftHand"` (required by `tools/pose_baker.gd:152, 345–352`, which solves `LeftHand` global basis directly from `shield_n_h` and `shield_c_h`).
- **Target Grip Offset (relative to `LeftHand`):**
  - Shift `offset_position` **outward along the shield's front-face normal** by **`0.045–0.060 m`** (so the buckler's rear strap sits at the palm/knuckles and the entire hand sits behind the metal dome).
  - Pull the distal `+Y` shift back from `0.05 m` to **`0.01–0.03 m`** so the wrist/fingers sit centered inside the `0.18 m` radius rather than near the outer rim.
  - Tune `offset_rotation_deg` so the buckler face sits parallel to the back/outer plane of the left hand (zero skewed tilt that lets fingertips clip one edge).

### Exact Changes for the Coder
1. **Verify `LeftHand` normal sign:** Run `run_game.bat -- --bake-moves --probe` or inspect `Attach_prop_buckler` in Godot (`F2` draws the cyan shield disc + normal line via `hitbox_debug.gd:60–66`) to identify which `LeftHand` axis aligns with `_shield_normal_local`.
2. **`config/assets.cfg:134–135`:** Update `[prop_buckler]` `offset_position` (add `+0.05 m` along the verified outward normal axis; tighten `Y` from `0.05` to `~0.02 m`) and refine `offset_rotation_deg` so the hand sits squarely behind the back strap.
3. **`config/hero_moves.cfg` (`[move_combat_idle]`, `[move_shield_block]`):** Re-run `run_game.bat -- --bake-moves --verify` so `hand_target = _to_sk(p.shield) - lb * shield_c_h` automatically pulls the left hand `5 cm` further back behind the same world-space shield target!
4. **Verify visually & automatically:** Run `run_game.bat -- --measure-hits --pose-shots=<dir>` and `--block-shots=<dir>` (checking `calm_front`, `combat_front`, `combat_side`, `block_front`, `block_side`) and `--qa --qa-only=moves,block_matrix` (confirming 0 hand-poke and 0 shield-into-torso/head self-clipping).

---

## Item 4 — Block Angle Check

### How It Works Now
- **Files & nodes:** `Hero.receive_hit()` (`hero.gd:706–712`), `Monster._sweep_hand()` (`monster.gd:334–351`), `CharacterVisual.shield_disc()` (`character_visual.gd:411–415`), `Hitbox.sweep_disc()` (`hitbox.gd:77–92`), `config/hero_moves.cfg:93–99` (`[move_shield_block]`), `CombatTuning.block_arc_deg = 150.0` (`combat_tuning.gd:100`).
- **Critical finding in code:** On the real rigged hero (`hero.glb` + `buckler.glb`), **`Game.tuning.block_arc_deg` is NEVER used!** Look at `hero.gd:709–711`:
  ```gdscript
  var blocked := hit.on_shield
  if visual.shield_disc().is_empty():
      blocked = from_dir == Vector3.ZERO or forward().angle_to(from_dir) <= deg_to_rad(t.block_arc_deg * 0.5)
  ```
  `block_arc_deg` is only a fallback for placeholder models without a shield!
- Blocking on the real hero uses ONLY `hit.on_shield` from `Monster._sweep_hand()`:
  - `move_shield_block` places the `0.19 m`-radius shield disc at actor-space `Vector3(-0.02, 0.55, 0.25)` (`2 cm` left of centre, `25 cm` forward) with `face = Vector3(0, 0.08, 1)` (pointing dead-front).
  - A swipe is blocked if the swept monster hand (`radius = 0.12 m`) touches the `0.19 m` disc, OR if the line from the body contact point to the hero's spine passes within `0.12 m` of the disc.

### Evaluation: Is the Current Block Angle Correct?
- **Straight-on (`0°`) with `shield_block`:** **Correct.** `autotest.gd:574–579` confirms `0°` is blocked and `+100°` / `180°` hit; `qa_run.gd` `_scn_block_matrix` passed with 0 bugs.
- **Angled frontal hits (`~35°–60°`) or when the shield faces slightly to the side:** **NO — it is genuinely too narrow and inconsistent, for three concrete reasons:**
  1. **Geometry mismatch:** The shield disc has radius `0.19 m` at `z = 0.25 m` (shifted `2 cm` left to `x = -0.02`), giving a pure geometric half-angle of `atan(0.19 / 0.25) = 37.2°` (`74.5°` total span) in front of a **`0.26 m`-radius** body capsule. When a monster swipes from a **front-right angle (`+35°` to `+60°`)**—or whenever the shield tilts `15°–30°` to the side (foreshortening its width to `0.19 * cos(30°) = 0.165 m`, or using alternate clips `block5`/`block3`/`block_parry`)—the hand clips the exposed right shoulder (`x = +0.26 m`) without hitting the shield disc (`x_max = +0.17 m`).
  2. **Confirmed rim instability in QA:** `docs/QA_REPORT.md` line 103 (`D8`) explicitly logged **16 matrix cells** where blocked vs. hit depended on 1–2 tick race order between the disc rim and body capsule!
  3. **Dead `block_arc_deg` blocks Item 9:** Because `block_arc_deg` is bypassed on real models, Item 9's F3 `"Block Angle"` live slider would have zero effect unless blocking actually respects `block_arc_deg`.
- **Unconfirmed:** The exact degree threshold between `35°` and `75°` where `shield_block` first leaks hits on the right vs. left side could not be measured interactively without running Godot (`autotest.gd` tests only `0°`, `100°`, `180°`).

### Target Behavior & Proposed Angle
- **Proposed Frontal Block Angle: `120°` (`±60°` around `hero.forward()`).**
  - **Reasoning:**
    - `±60°` reliably blocks every frontal and front-diagonal attack (`0°` through `±55°`) even when the shield faces slightly to the side, eliminating all 16 rim coin-flip cells (`QA_REPORT.md` D8).
    - `±60°` keeps true flanks (`70°–100°`) and back attacks (`180°`) **unblocked**, preserving pack-flanking danger and keeping all existing `autotest.gd:574–579` checks (`0°` blocked, `100°` hit, `180°` hit) 100% green! (The old fallback `150°` / `±75°` is too wide and blocks near-90° side hits.)
    - Makes `block_arc_deg` live and meaningful for Item 9's F3 slider (`0°–180°`).
- **Rule in `Hero.receive_hit()`:**
  - Use `from_dir` vs. `hero.effective_block_arc_deg()` (`default 120.0°`) as the authoritative frontal block check when `state == State.BLOCK` and the hero has a shield (`visual.shield_shown` / `shield_unlocked`), while **keeping `shield_disc()`** to place the spark/block contact point on the buckler face (and keeping `hit.is_blockable` ready for red attacks per `block_gauge_spec.md`).
  - Also centre `[move_shield_block]` in `config/hero_moves.cfg:96` to `shield = Vector3(0.0, 0.55, 0.26)`, `face = Vector3(0.0, 0.08, 1.0)` so the visual shield aligns squarely with the `120°` cone.
  - **Decision note for Lior:** `D1` kept the pure shield-disc hit test; adopting the `120°` frontal arc slightly broadens `D1` to guarantee frontal reliability and make F3's block-angle slider work. If Lior prefers pure-disc with zero arc override in normal gameplay, keep `hit.on_shield` as default and raise `shield_radius` from `0.19` to `0.22 m` (leaving F3's block-angle slider as an arena-only arc-override toggle).

### Exact Changes for the Coder
1. **`scripts/core/combat_tuning.gd:100` & `config/tuning.tres:38`:** Change `block_arc_deg` default from `150.0` to **`120.0`**, and update its doc comment (no longer placeholder-only).
2. **`scripts/actors/hero.gd:709–712`:** Replace the placeholder-only fallback with:
   ```gdscript
   var half_arc := deg_to_rad(effective_block_arc_deg() * 0.5)
   var in_arc := from_dir == Vector3.ZERO or forward().angle_to(from_dir) <= half_arc
   var blocked := in_arc and (not visual.shield_disc().is_empty() or visual.is_placeholder)
   ```
   (Use `hit.contact` if `hit.on_shield`, else project onto `shield_disc()[0]` for sparks.)
3. **`config/hero_moves.cfg:96–99`:** Centre `shield` at `x = 0.0` (`Vector3(0.0, 0.55, 0.26)`) and re-bake.
4. **`scripts/core/qa_run.gd:1548–1565` (`_scn_block_matrix`) & `scripts/core/autotest.gd:572–580`:** Update `block_matrix`'s `truth` check to validate against `block_arc_deg` (instead of flagging `res == "blocked" and first_disc < 0` as a bug), and add `autotest` checks at `+45°` and `-45°` (both `"blocked"`).

---

## Item 5 — "Blocked" Feedback Popup

### How It Works Now
- **Files & nodes:** `Hero.receive_hit()` (`hero.gd:712–730`) and `Fx` autoload (`scripts/core/fx.gd:124–141, 170–183, 284–304`).
- On a blocked hit, `hero.gd:715–718` plays `Fx.shake(0.15)`, `Fx.sparks(at, from_dir, Fx.COLOR_WHITE, 0.8)`, and `Sfx.play(&"block")`, with **no text popup**.
- `Fx` already maintains a zero-allocation pool of `NUMBER_POOL = 14` `Label3D` nodes (`pixel_size = 0.0045`, `font_size = 64`, `outline_size = 14`, `outline_modulate = Color(0.16, 0.06, 0.14, 1)`, `billboard = BILLBOARD_ENABLED`, `no_depth_test = true`, `render_priority = 40`) driven in **real time** (`real_dt`, ignoring hit stop) via `Fx.text(pos, txt, color, size, life)`.
- Normal damage numbers (`Fx.number()` at `fx.gd:284–288`): `size = 1.0`, `life = 0.70 s`, pop scale `1.0 → 1.6×` over `0..0.18 u`, rise `+0.55 m` in Y, fade out `0.65..1.0 u`.

### What Is Wrong
- Players get sparks and a sound on block, but no quiet text confirmation distinguishing a clean block from a glance or miss.

### Target Behavior
Reuse `Fx.text()` directly — **no new UI system, no per-frame allocation** — tuned to read slightly **quieter** than damage numbers:
- **Text:** `"Blocked"` (title case, no exclamation mark).
- **Size:** **`0.68`** (`68%` of a normal `1.0` damage number — compact and non-intrusive).
- **Color:** Cool muted steel-silver **`Color(0.78, 0.88, 0.98, 1.0)`** with matching dark outline `Color(0.10, 0.12, 0.18, 1.0)` (visually distinct from white/gold attack damage and pink hero-hurt damage, and noticeably calmer).
- **Duration:** **`0.55 s`** (shorter than `0.70 s` damage numbers so consecutive blocks never stack into clutter).
- **Position:** **`global_position + Vector3(0.0, 1.38, 0.0)`** (just above the `1.20 m` hero's head, `8 cm` above hero-hurt numbers at `y = 1.30`, with tight XZ jitter `±0.06 m` instead of `±0.15 m`).
- **Motion / Pop:** Subtle `1.15×` pop (instead of `1.60×` used by damage numbers) and shorter rise `+0.35 m` so it whispers rather than shouts.

### Exact Changes for the Coder
1. **`scripts/core/fx.gd`:**
   - Raise `NUMBER_POOL` from `14` to **`20`** (L17) so pack fights + block popups never recycle active labels early.
   - Add two lightweight parallel arrays `_num_pop: Array[float]` (default `0.60`) and `_num_rise: Array[float]` (default `0.55`), initialized in `_ready()`.
   - Extend `Fx.text(pos: Vector3, txt: String, color: Color, size := 1.0, life := 0.8, pop_amt := 0.6, rise := 0.55, jitter := 0.15) -> void` (all new parameters have backward-compatible defaults!).
   - Use `_num_pop[i]` and `_num_rise[i]` in `_process()` (L179, L181).
   - Add a tiny helper `Fx.blocked(pos: Vector3) -> void` calling `text(pos, "Blocked", Color(0.78, 0.88, 0.98, 1.0), 0.68, 0.55, 0.15, 0.35, 0.06)`.
2. **`scripts/actors/hero.gd:717`:** Immediately after `Fx.sparks(...)` inside the `if state == State.BLOCK and blocked:` branch, add:
   ```gdscript
   Fx.blocked(global_position + Vector3(0.0, 1.38, 0.0))
   ```

---

## Item 6 — Hero Outfit Redesign (Brief Only — Zero Generation)

### How It Works Now
- **Files & references inspected:** `assets/characters/hero/hero.glb` (`12k` tris, `1.18 m`), `references/hero_front.jpeg`, `references/hero_back.jpeg`, `references/monster_front.jpeg`, `Hakuyo-wt/meshy-assets/references/previews/contact_sheet_scale.png`, `assets/portraits/portrait_knight_calm.png`, `portrait_knight_guarded.png`, `scripts/ui/hud.gd:283–297`.
- **What is wrong (confirmed directly from the renders):**
  - Hero wears a **dark charcoal-brown tunic (`#3B3733`)**, dark charcoal trousers, dark charcoal boots, bell-flared sleeves, crimson scarf, and pale silver hair.
  - Every cultist enemy (`Hooded Cultist`, `Cultist Caster`, `Cultist Summoner`, `Bell Warden`) wears a **dark charcoal-brown / ash-grey hooded cloak (`#3E3A37`)**, dark boots, crimson/violet/gold trim, and a pale white skull mask.
  - At the fixed `9.4 m` orthographic camera (`~118 px` tall at 1080p) on dark mossy slate (`floor_dusk.png`), both Hero and Cultists read as **dark charcoal bodies topped with a pale head circle and crimson accents** — causing the hero to disappear inside packs of 3–6 cultists.

### Target Hero Look (Distinct Value, Hue & Silhouette)
Design goal: **immediate figure-ground separation** against every dark-cloaked enemy AND the dark dusk floor, while staying firmly inside Hakuyō's hand-painted Japanese dusk aesthetic (grieving, grounded, chibi — no neon or heavy plate armor per `docs/Hakuyo-game-design.md` L85).

- **Palette (Warm Light-Mid Value vs. Enemies' Dark Charcoal):**
  - **Outer Surcoat / Cropped Adventurer's Haori:** **Weathered Ivory / Warm Parchment (`#DDD4C4`)** — lifts `~45%` higher in luminance than every enemy cloak and the slate floor!
  - **Collar, Cuffs, Under-Tunic & Trousers:** **Deep Slate-Indigo (`#2E3D59`)** — cool traveler's indigo (distinct hue from enemy charcoal-brown/black).
  - **Belt, Cross-Strap & Boots:** **Warm Saddle-Tan Leather (`#7C5436`)** with **burnished antique-brass clasp (`#C89F46`)**.
  - **Signature Crimson Scarf (kept for lore `D22`/`D25`):** **Rich Vermilion-Crimson (`#C8322A`)** — now pops cleanly against the **ivory surcoat** instead of blending into the cultist's crimson hood trim.
  - **Hair & Eyes (unchanged):** Silver-white hair and warm amber eyes (matches `docs/Hakuyo-game-design.md` L85).
- **Silhouette & 2 Signature Pieces (Opposite the Cultists' Bell-Cloak):**
  1. **Cinched Mid-Thigh Ivory Surcoat + Tapered Indigo Trousers:** Clean waist cinch with a tan leather belt and visible indigo legs/tan boots — breaks completely from every cultist's shapeless bell-shaped cloak silhouette.
  2. **Long Asymmetric Trailing Crimson Scarf Tail + Single Tan Leather Cross-Strap (Left Shoulder to Right Hip):** Gives an unmistakable directional read from the `-30°` back/three-quarter camera view (especially in motion/rolls) without adding horns or heavy armor.

### Readability Against Every Enemy Type & Environment
| Compare Against | Enemy Visual | Hero Contrast |
| --- | --- | --- |
| **Hooded Cultist (Melee)** | Dark charcoal bell-cloak + crimson hood rim + white skull | Bright ivory cinched surcoat + indigo legs + tan boots (high luminance + silhouette split) |
| **Cultist Caster** | Dark charcoal cloak + violet trim + dark staff | Warm ivory & crimson vs. dark charcoal & cool violet |
| **Cultist Summoner** | Muted ash-grey cloak + faded gold trim + iron censer | Crisp ivory + deep indigo + vibrant crimson scarf vs. dusty monochrome grey |
| **Bound Shade (Minion)** | `0.65×` translucent dark violet silhouette | Solid bright ivory vs. ghostly dark violet |
| **Bell Warden (Boss 1)** | `1.93 m` dark charcoal/crimson monolith + straw rope | Compact bright ivory/indigo figure pops cleanly beside the towering dark boss |
| **Dusk Floor (`floor_dusk.png`)** | Mid-dark cool mossy slate flagstones | Warm parchment ivory & crimson read cleanly at both Low and Medium quality |

### Assets That Need Changing (Brief Only — Choose Path A or Path B)
- **Path A — Texture Repaint + Minor Blender Trim on Existing `hero.glb` (Recommended, `0` Meshy credits, preserves all 30+ clips & `moves.res`):**
  1. `assets/characters/hero/hero.glb` (1024×1024 base-color texture): repaint tunic body to weathered ivory (`#DDD4C4`), cuffs & trousers to slate-indigo (`#2E3D59`), paint tan leather waist belt/cross-strap & boots (`#7C5436`) with brass clasp (`#C89F46`), keep crimson scarf/hair/face intact. *(Optional: slightly lengthen the back scarf tail mesh in Blender while keeping `≤12k` tris, 1 mesh, 1 material, 1024 tex, 24 bones per PR #14 `docs/PERF_BUDGET.md`.)*
  2. `assets/portraits/portrait_knight_calm.png` & `portrait_knight_guarded.png`: update visible tunic shoulder/collar below the red scarf from dark charcoal to weathered ivory + indigo collar trim.
  3. `scripts/ui/hud.gd:283–297` (`Portrait` fallback widget): update background/tunic accent to match.
  4. `docs/Hakuyo-game-design.md` L85 (Claude doc edit): update `"dark charcoal tunic"` wording.
- **Path B — Brand-New Sculpted Hero Mesh (Requires Lior's credit approval — only if a new sculpted haori/strap silhouette is wanted):**
  - Concept art prompt (`2` Nano Banana images: front & back A-pose, `18` credits at `nano-banana-pro` `9` cr each): *"Chibi human knight protagonist for hand-painted 2.5D isometric RPG (Lunarium style), 1.2 m chibi proportions, silver-white messy hair, warm amber eyes, vibrant crimson scarf with a long trailing tail down the back, weathered warm-ivory mid-thigh adventurer surcoat with deep slate-indigo collar and sleeve cuffs, cinched tan leather belt and diagonal leather chest strap with brass buckle, slate-indigo tapered trousers, tan leather boots, no helmet, no horns, no plate armor, empty hands in A-pose, stylized hand-painted flat colours with soft highlights, no baked shadows, front and back turnaround on neutral grey background."*
  - Mesh (`30` cr) + auto-rig (`5` cr) + retargeting existing 30+ clips in Blender onto the identical 24-bone Meshy skeleton (`0` clip cr, high engineering risk) + updated 2 portraits (`18` cr) = `71` credits minimum, plus re-running `--bake-moves` and `--measure-hits`.

---

## Item 7 — Physical Defense Stat

### Check: Does Any Defense Value Already Exist?
- **In game code (`scripts/`):** **No.** Neither `Hero`, `Monster`, `HitInfo`, nor `CombatTuning` has any defense field.
- **In docs / decisions:** `docs/Hakuyo-game-design.md` L196 lists `Defense` as a future core stat; `D48` (PR #12, Claude recommendation) had set *"No Defense in Chapter 1"*. This spec introduces **physical Defense now** (no Magic Defense yet), superseding that line of `D48` upon Lior's approval.

### Target Behavior & Exact Formula
- **Core Rule:** Every character and enemy has a physical `defense` stat (default base = **`1`**). Physical Defense is **subtracted** from incoming damage, clamped to a minimum damage floor so a hit **never deals `0`**.
- **Shield Defense Bonus:** While the hero has a shield equipped (i.e., `shield_unlocked == true` in story mode per `D82`, or always equipped in the `D81` combat arena — active even when not actively holding RMB!), the shield adds a **large flat `shield_defense_bonus`** to the hero's `effective_defense()`, **on top of** enabling RMB blocking!
  - Note on punches in the arena (`D81`): When switching to unarmed (`Q`) in the arena, `visual.shield_shown` becomes `false` (`hero.gd:177`); while unarmed/fists-only (`not is_sword()` in arena or `not shield_unlocked` in story), **`shield_defense_bonus` does NOT apply** (`effective_defense() = defense`, i.e., `1`), so playtesters can directly feel the defense jump of equipping the shield!
- **Exact Formula (Ordered with Crit from Item 8 — see Item 8 for full rationale):**
  1. `raw = attacker_base_damage`
  2. `pre_def = raw * attacker.crit_damage if is_crit else raw`
  3. `after_def = maxf(MIN_DAMAGE, pre_def - target.effective_defense())`, where **`MIN_DAMAGE = 1.0`**
  4. If **unblocked:** `final_damage = after_def`
  5. If **blocked** (Hero in `State.BLOCK` and hit passes Item 4 block check):
     `final_damage = maxf(MIN_BLOCKED_CHIP, after_def * block_chip_mult)`
     where `block_chip_mult = 0.20` and **`MIN_BLOCKED_CHIP = 0.5`** (or `1.0` if Lior wants integer-only HP; `0.5` ensures a blocked hit **always** takes strictly less HP than an unblocked `1.0`-floor hit even at low Tier A damage!).
- **Starting Defense Values (`Proposal`):**

| Character / Enemy | Base Defense | Shield Bonus (Equipped) | Effective Defense | Context |
| --- | ---: | ---: | ---: | --- |
| **Hero (Arena POC default, `14`-dmg monster)** | `1` | **`+4`** (when armed w/ shield; `+0` unarmed) | **`5`** (shield) / `1` (fists) | Cuts unblocked `14` → `9` (`-36%`); blocked chip `9 × 0.2 = 1.8` HP |
| **Hero (Ch. 1 `D82` small numbers)** | `1` | **Tier 1 `Driftwood`: `+3`** / **Tier 2 `Cedar`: `+5`** / **Tier 3 `Shrine-Iron`: `+7`** | `1` (fists/sword) → `4 / 6 / 8` (w/ shield) | Earned at Tide Cave Shrine right before Bell Warden (`8–12` swipe → `4–8`, `22` slam → `18`) |
| **Arena Monster (POC default)** | **`1`** | — | **`1`** | Everyone starts at `1` |
| **Tier A (`Pine Shore` / `Tide Cave`)** — Melee, Caster, Summoner, Bound Shade | **`1`** | — | **`1`** | Matches "everyone starts at 1" |
| **Tier B (`Mist Terraces` / `Sunken Temple`)** — Melee / Summoner / Caster / Minion | `2` / `2` / `1` / `1` | — | `1–2` | Mild armor climb for Area 2 |
| **Tier C (`Torii Heights` / `Blank Sanctum`)** — Melee / Summoner / Caster / Minion | `3` / `3` / `2` / `1` | — | `1–3` | Rewards Tier 2–3 sword upgrades |
| **Bosses** — `Bell Warden` (D1) / `Lantern Abbot` (D2) / `Many-Masked` (D3) | **`2`** / **`4`** / **`6`** | — | `2 / 4 / 6` | Bosses feel noticeably armored without nullifying light hits (`min 1`) |

- **Interaction with Fist vs. Sword Damage:**
  - Because Defense subtracts a flat value per hit:
    - **Arena POC (`DEF = 1`):** Fists `10 / 12 / 24` → **`9 / 11 / 23`**; Sword `14 / 16 / 30` → **`13 / 15 / 29`**.
    - **Ch. 1 Small Numbers (`L1` weapon hit `3–7`, `DEF = 1`):** Fists hit 1 `3–7` → **`2–6`**, hit 2 `4–8` → **`3–7`**, hit 3 `7–17` → **`6–16`**. Against `Bell Warden` (`DEF = 2`), having earned the Sword at `Pine Shore Shrine` (`D82`, adding Tier 1 `+1/+2` weapon bonus) cleanly overcomes his `2` DEF while fists hit harder against `DEF = 1` cultists and still never drop below `1`.

### Exact Changes for the Coder
1. **`scripts/actors/combat_math.gd`:** Add one pure static helper:
   ```gdscript
   const MIN_HIT_DAMAGE := 1.0
   const MIN_BLOCKED_CHIP := 0.5

   static func resolve_damage(raw: float, is_crit: bool, crit_mult: float,
           target_def: float, blocked: bool, block_chip_mult: float) -> Dictionary:
       var pre_def := raw * crit_mult if is_crit else raw
       var after_def := maxf(MIN_HIT_DAMAGE, pre_def - maxf(target_def, 0.0))
       var final_dmg := maxf(MIN_BLOCKED_CHIP, after_def * block_chip_mult) if blocked else after_def
       return {
           "raw": raw,
           "pre_def": pre_def,
           "after_def": after_def,
           "final": final_dmg,
       }
   ```
2. **`scripts/actors/hit_info.gd`:** Add `var raw_damage := 0.0`, `var after_defense_damage := 0.0`, `var was_blocked := false` (keeping `damage` as the final applied damage so all existing callers stay compatible!).
3. **`scripts/core/combat_tuning.gd` & `config/tuning.tres`:** Add `@export var hero_base_defense := 1.0`, `@export var hero_shield_defense_bonus := 4.0`, `@export var monster_base_defense := 1.0`.
4. **`scripts/actors/hero.gd`:**
   - Add `var defense := 1.0`, `var shield_defense_bonus := 4.0` (initialized from `Game.tuning` in `_ready()`).
   - Add `func effective_defense() -> float`: returns `defense + (shield_defense_bonus if has_shield_equipped() else 0.0)`, where `has_shield_equipped()` returns `is_sword()` in arena (and `shield_unlocked` once story progression lands).
   - In `Hero.receive_hit()` (`hero.gd:712–731`), call `CombatMath.resolve_damage(hit.raw_damage, hit.is_crit, hit.crit_multiplier_used, effective_defense(), state == State.BLOCK and blocked, t.block_damage_mult)`, write `hit.after_defense_damage`, `hit.damage`, `hit.was_blocked`, store `last_hit_taken` snapshot (for F3 Item 9), and apply `hit.damage` to `_apply_damage()`.
5. **`scripts/actors/monster.gd`:**
   - Add `var defense := 1.0` (initialized from `Game.tuning.monster_base_defense` in `_ready()`), `func effective_defense() -> float: return defense`.
   - In `Monster.take_hit()` (`monster.gd:399–405`), call `CombatMath.resolve_damage(hit.raw_damage, hit.is_crit, hit.crit_multiplier_used, effective_defense(), false, 1.0)`, update `hit.after_defense_damage` & `hit.damage`, store `last_hit_taken`, and subtract `hit.damage` from `hp`.
   - Note: `Hero._land_hit()` (`hero.gd:647–649`) calls `target.take_hit(hit)` **before** `Fx.enemy_hit(target.global_position, hit)`, so mutating `hit.damage` inside `take_hit()` automatically displays the exact post-defense damage number on screen!

---

## Item 8 — Critical Hits (Hero & Enemies)

### Check: Does Anything Like This Already Exist?
- **Yes, partially (Hero-only, higher defaults):**
  - `scripts/core/combat_tuning.gd:93–94` & `config/tuning.tres:35–36`: `crit_chance = 0.15` (`15%`), `crit_multiplier = 1.6` (`1.6×`).
  - `scripts/actors/hero.gd:636–637`: Hero rolls `hit.is_crit = randf() < t.crit_chance` and multiplies `hit.damage` by `t.crit_multiplier`.
  - `scripts/actors/monster.gd:376–390`: **Monsters do NOT roll crits at all** (`hit.is_crit` is always `false`).
  - `scripts/actors/hero.gd:739`: Enemy damage numbers on the hero hard-code `crit = false`.
  - `scripts/core/fx.gd:284–288`: Crit damage numbers show `amount + "!"` in `COLOR_GOLD` at `size = 1.5`, `life = 0.85 s`.
- **Conflict with older docs:** `docs/Hakuyo-game-design.md` L173 and `Deliverables/data_draft/levels.json` used `15% / 1.6×` (Hero-only). Item 8 changes the default for **every character and enemy** to **`3%` Crit Rate (`0.03`) and `1.25×` Crit Damage (`1.25`)**.

### Target Behavior & Exact Formula
- **Per-Actor Stats:** Every `Hero` and `Monster` owns `crit_rate: float` (default **`0.03`** = `3%`) and `crit_damage: float` (default **`1.25`** = `1.25×`), initialized from `CombatTuning` (`hero_crit_rate`, `hero_crit_damage`, `monster_crit_rate`, `monster_crit_damage`) and editable per actor in F3 (Item 9).
- **Order Relative to Defense (Crit FIRST, then Defense, then Block Chip):**
  $$\text{pre\_def} = \begin{cases} \text{raw} \times \text{attacker.crit\_damage} & \text{if } \text{randf}() < \text{attacker.crit\_rate} \\ \text{raw} & \text{otherwise} \end{cases}$$
  $$\text{after\_def} = \max\bigl(1.0,\; \text{pre\_def} - \text{target.effective\_defense}()\bigr)$$
  $$\text{final} = \begin{cases} \max\bigl(0.5,\; \text{after\_def} \times \text{block\_chip\_mult}\bigr) & \text{if blocked} \\ \text{after\_def} & \text{if unblocked} \end{cases}$$
  - **Why Crit before Defense:** A critical blow punches through armor rather than being flattened into `1 × 1.25 = 1.25` when `raw ≈ defense`. It also keeps `raw → crit → defense → block` identical for both Hero and Monster hits and cleanly inspectable in the F3 last-hit readout.
- **On-Screen Crit Number Style (Consistent with Subtle `"Blocked"` Popup):**
  - Reduce the old loud `1.50×` size / `1.60×` pop so crits read crisply without overwhelming the screen:
    - **Format:** Rounded integer + `"!"` (e.g., `17!`).
    - **Scale:** **`1.20`** (20% larger than normal `1.0` numbers; down from `1.50`).
    - **Pop & Rise:** `pop_amt = 0.35` (down from `0.60`), `rise = 0.55 m`, `life = 0.80 s` (vs. normal `0.70 s`, `"Blocked"` `0.55 s`).
    - **Colors:**
      - **Hero critting an enemy:** warm gold `Fx.COLOR_GOLD = Color(1.0, 0.84, 0.36, 1.0)` (outline `Color(0.24, 0.14, 0.04, 1.0)`).
      - **Enemy critting the hero (unblocked):** warm amber-orange `Color(1.0, 0.58, 0.30, 1.0)` (distinct from normal hero-hurt rose `Color(1.0, 0.45, 0.50)` and hero gold crits!).
      - **Enemy critting a blocking hero:** still shows the subtle `"Blocked"` popup (Item 5); F3 last-hit log records `Crit: Yes | Block: Yes`.
    - **Hit feel:** Keep subtle `zoom_punch(0.015)` (down from `0.02`) and `Sfx.play(&"hit_crit")` on hero crits only (don't zoom-punch the player on enemy crits).

### Exact Changes for the Coder
1. **`scripts/core/combat_tuning.gd` & `config/tuning.tres`:** Change `crit_chance` default from `0.15` → **`0.03`** and `crit_multiplier` from `1.6` → **`1.25`**, and add `monster_crit_chance := 0.03` and `monster_crit_multiplier := 1.25`.
2. **`scripts/actors/hit_info.gd`:** Add `var crit_multiplier := 1.0` (stores the attacker's crit multiplier used by `CombatMath.resolve_damage()`).
3. **`scripts/actors/hero.gd`:**
   - Add `var crit_rate := 0.03` and `var crit_damage := 1.25` (loaded from `Game.tuning` in `_ready()`).
   - In `_land_hit()` (`hero.gd:636–637`): set `hit.raw_damage = effective_attack_damage(i)`, `hit.is_crit = randf() < crit_rate`, `hit.crit_multiplier = crit_damage` (leave final defense subtraction to `target.take_hit(hit)`).
   - In `receive_hit()` (`hero.gd:739`): pass `hit.is_crit` and color `Color(1.0, 0.58, 0.30)` when `hit.is_crit` else `Color(1.0, 0.45, 0.50)` into `Fx.number()`.
4. **`scripts/actors/monster.gd`:**
   - Add `var crit_rate := 0.03` and `var crit_damage := 1.25` (loaded from `Game.tuning` in `_ready()`).
   - In `_try_hit_hero()` (`monster.gd:380`): set `hit.raw_damage = attack_damage` (initialized from `t.monster_damage`), `hit.is_crit = randf() < crit_rate`, `hit.crit_multiplier = crit_damage`.
5. **`scripts/core/fx.gd:284–289`:** Update `Fx.number()` so `crit` uses `size = 1.20`, `life = 0.80`, `pop_amt = 0.35`, and respects a custom `color` override when passed for enemy crits on the hero (e.g., `crit_color` parameter defaulting to `COLOR_GOLD`).

---

## Item 9 — Arena Stats & Tuning Panel (`F3`)

### What `F3` Shows Now
- **Files & nodes:** `scripts/core/game.gd:162–163, 247–258, 279–292` and `scenes/main.tscn:88`.
- Pressing `KEY_F3` toggles `Game._perf_label` (a single `Label` at `Vector2(1500, 20)`, size `400×160`, on `Game._overlay_layer` `CanvasLayer` layer `100`).
- Refreshed every `0.25 s`, it displays **4 read-only performance lines only:**
  - `FPS` and frame time (`ms`)
  - `draw calls`
  - `triangles`
  - `quality` (`Low`/`Medium`) and `scale` (`scaling_3d_scale`)
- Bottom hint bar (`scenes/main.tscn:88`) labels it `F3 perf`.

### What Is Wrong
- Playtesters have no live view of combat stats (HP, Attack, Defense, Crit, Block Angle, Last Hit breakdown, Anim State) and cannot tweak Hero or Enemy combat values on the fly without editing `tuning.tres` and pressing `F6` (which mutates files or requires Movement Lab's `Save`).

### Target Behavior (Arena-Only Side Panels)
- **Arena-Only Gate (`D81`):**
  - Add an `@export var is_combat_arena := true` flag on `scripts/core/arena.gd` (or group `"combat_arena"` on `Arena` in `scenes/main.tscn`, never present on world maps `area_hub`, `area_1..3`, `dungeon_1..3`).
  - Pressing `F3` in the combat arena toggles the new `ArenaStatsPanel` (`CanvasLayer` layer `25`, plus keeps a compact 2-line perf readout embedded at the top-right so FPS/draws/tris remain visible).
  - Pressing `F3` in normal world maps does **NOT** open the stats/tuning panel (at most toggles the lightweight perf readout, or no-op in release).

- **Screen Layout (1920×1080 base canvas; unobstructed center viewport for fighting!):**
  - **Left Panel — HERO (`x = 16, y = 148, width = 340, height ≤ 880` — sits cleanly below the top-left portrait/HP/dash HUD `y = 22..130` and above the bottom hint bar `y = 1046`):**
    1. **Live Readouts (`10 Hz` refresh):**
       - `HP`: `100.0 / 100.0` (red highlight)
       - `State / Anim`: `MOVE | clip: combat_idle (0.42s)`
       - `Block`: `Shield: ON | Blocking: NO | Arc: 120°` (`Shield: OFF` while unarmed)
       - `Effective Stats`: `ATK 14/16/30 (sw) | DEF 5 (1+4) | CRIT 3% x1.25`
       - `Last Hit Taken`: `Raw 14.0 -> Def 9.0 -> Final 1.8 | Crit: No | Block: Yes` (or `—` before first hit)
       - `Last Hit Dealt`: `Raw 14.0 -> Crit 17.5 -> Def 16.5 | Crit: Yes | Block: No`
    2. **Live Editable Controls** (each row: compact label + `HSlider` + numeric readout + `[-]` / `[+]` micro-buttons for exact values):
       - **HP** (`1..500`, step `5`) & **Max HP** (`10..500`, step `10`) + `[Full]` button
       - **Attack (Hit 1 Base / Scale):** slider for `attack_scale` (`0.25x..3.00x`, step `0.05`) OR direct `Hit 1` base (`1..100`, step `1`, scaling hits 2 & 3 proportionally) — shows live `14 / 16 / 30`
       - **Defense (Base)** (`0..50`, step `1`) & **Shield DEF Bonus** (`0..30`, step `1`)
       - **Crit Rate** (`0%..100%`, step `1%`) — lets testers set `0%` or `100%` for deterministic tests!
       - **Crit Damage** (`1.00x..3.00x`, step `0.05`)
       - **Block Angle** (`0°..180°`, step `5°`)
       - **Move Speed** (`1.0..6.0 m/s`, step `0.1`)
    3. **Footer:** `[ Reset Defaults ]` button (resets Hero, all Enemies, and arena overrides back to the session-start snapshot in one click).
  - **Right Panel — ENEMIES + Compact Perf Strip (`x = 1920 - 356, y = 16`):**
    - **Top Perf Header (`height = 68 px`):** Compact 2-line version of old `F3`: `120 FPS (8.3ms) | Low 0.75` / `Draws 68 | Tris 25k`.
    - **Enemy Panel (`y = 92, width = 340, height ≤ 936`, wrapped in `ScrollContainer`):**
      - **Enemy Picker (`OptionButton`):** Lists every node in group `"enemy"` (`Enemy 1: Hooded Cultist`, etc.) + `"Apply edits to all"` checkbox (future-proof for `D81` arena pack testing!).
      - **Live Readouts (`10 Hz`):**
        - `HP`: `160.0 / 160.0`
        - `State / Anim`: `WINDUP | clip: attack (0.18s)`
        - `Block`: `None (N/A)` *(displays block state/angle if an enemy ever gains blocking)*
        - `Last Hit Taken`: `Raw 14.0 -> Def 13.0 | Crit: No | Block: No`
        - `Last Hit Dealt`: `Raw 14.0 -> Def 9.0 -> Final 1.8 | Crit: No | Block: Yes`
      - **Live Editable Controls:**
        - **HP** (`1..5000`, step `5`) & **Max HP** (`10..5000`, step `10`)
        - **Attack** (`1..100`, step `1`)
        - **Defense** (`0..50`, step `1`)
        - **Crit Rate** (`0%..100%`, step `1%`)
        - **Crit Damage** (`1.00x..3.00x`, step `0.05`)
        - **Move Speed** (`0.5..5.0 m/s`, step `0.1`)
      - **Quick Arena Buttons:** `[ Respawn ]`, `[ Passive: Off/On ]`.

### Where Each Value Lives & Safe Session-Only Wiring
**Hard rule: F3 edits apply instantly, exist ONLY for the current arena session, and NEVER write to `config/tuning.tres` or `data/*.json`!**

| Stat | Runtime Owner (In-Memory Property) | Initialized From | Safe Edit Hook (Zero Disk Mutation) |
| --- | --- | --- | --- |
| Hero HP / Max HP | `hero.hp`, `hero.max_hp` (`hero.gd:52–53`) | `Game.tuning.hero_max_hp` | Direct write + `hero.hp_changed.emit(hp, max_hp)` |
| Hero Attack | `hero.attack_damage_mult := 1.0` (new on `hero.gd`) | `1.0` (multiplies `_arr(&"damage", i)`) | Direct write on `Hero` — `Game.tuning.sword_damage` / `combo_damage` untouched! |
| Hero Defense / Shield Bonus | `hero.defense`, `hero.shield_defense_bonus` (Item 7) | `Game.tuning.hero_base_defense`, `hero_shield_defense_bonus` | Direct write on `Hero` |
| Hero Crit Rate / Damage | `hero.crit_rate`, `hero.crit_damage` (Item 8) | `Game.tuning.crit_chance`, `crit_multiplier` | Direct write on `Hero` |
| Hero Block Angle | `hero.block_arc_deg` (new on `hero.gd`, Item 4) | `Game.tuning.block_arc_deg` (`120.0`) | Direct write on `Hero` |
| Hero Move Speed | `hero.move_speed_override := -1.0` (new; `-1` = use `Game.tuning.move_speed`) | `-1.0` (`Game.tuning.move_speed`) | Direct write on `Hero` so `F1 -> Save` can **never** leak an F3 speed edit into `tuning.tres`! |
| Enemy HP / Max HP | `monster.hp`, `monster.max_hp` (`monster.gd:31–32`) | `Game.tuning.monster_max_hp` | Direct write + `monster.hp_changed.emit(hp, max_hp)` |
| Enemy Attack | `monster.attack_damage` (new on `monster.gd`) | `Game.tuning.monster_damage` | Direct write on `Monster` |
| Enemy Defense | `monster.defense` (Item 7) | `Game.tuning.monster_base_defense` | Direct write on `Monster` |
| Enemy Crit Rate / Damage | `monster.crit_rate`, `monster.crit_damage` (Item 8) | `Game.tuning.monster_crit_chance`, `monster_crit_multiplier` | Direct write on `Monster` |
| Enemy Move Speed | `monster.move_speed` (new on `monster.gd`) | `Game.tuning.monster_move_speed` | Direct write on `Monster` (`_tick_chase` reads `move_speed` instead of `t.monster_move_speed`) |
| Last Hit Breakdown | `hero.last_hit_taken`, `hero.last_hit_dealt`, `monster.last_hit_taken`, `monster.last_hit_dealt` (Dictionaries `{raw, after_def, final, is_crit, was_blocked}`) | Empty `{}` | Populated inside `Hero.receive_hit()`, `Hero._land_hit()`, `Monster.take_hit()`, `Monster._try_hit_hero()` |
| Current Anim State | `Hero.State.keys()[hero.state]`, `hero.visual.current_clip()`, `hero.visual.current_time()` (same for `Monster`) | Live read | Read-only |

- **Mouse-Lock & `F1` Coexistence:**
  - Today `movement_lab.gd:269` overwrites `hero.mouse_locked = _mouse_on_panel()` every frame. If `ArenaStatsPanel` also writes `hero.mouse_locked`, the two panels will fight!
  - **Fix:** Add `Game.register_mouse_blocker(owner_id: StringName, blocked: bool)` (a tiny Dictionary in `scripts/core/game.gd`), and let `Hero` read `Game.is_mouse_locked() or mouse_locked` (keeping `hero.mouse_locked` working for existing autotest #69/#72!). Clicking sliders on either left or right F3 panel blocks hero attacks/blocks; clicking the open arena center still lets you attack, roll, and block immediately while watching numbers update live!
  - If `F1` Movement Lab is opened, keep it cleanly stacked or auto-hide the right Enemy panel while F1 is visible so nothing overlaps at `x = 1420..1890`.
- **Readability:** Dark semi-transparent `StyleBoxFlat` (`Color(0.08, 0.05, 0.12, 0.86)`, `10 px` radius, `12 px` padding, subtle lavender border `Color(0.75, 0.65, 0.90, 0.45)`), `15 px` font size, bold section headers (`HERO`, `ENEMY`), monospace/tabular readout rows, and zero overlap with the existing top-left HUD, top-center Monster bar, or bottom Hint bar.

### Exact Changes for the Coder
1. **`scripts/ui/arena_stats_panel.gd` (new):** Build the `CanvasLayer` (layer `25`, group `"arena_stats_panel"`) with left Hero panel, right Perf+Enemy panel, `_capture_defaults()` snapshot, live sliders/steppers, `10 Hz` readout refresh, `[Reset Defaults]`, and `Game.register_mouse_blocker(&"arena_stats", _mouse_on_panels())`.
2. **`scripts/core/arena.gd`:** Add `@export var is_combat_arena := true` and `add_to_group("combat_arena")` when true.
3. **`scripts/core/game.gd`:** Add `register_mouse_blocker()` / `is_mouse_locked()`; update `KEY_F3` (L162) to toggle `"arena_stats_panel"` when in `"combat_arena"` (keeping `_perf_label` as fallback outside the arena, and hiding `_perf_label` while `arena_stats_panel` shows its own compact perf header).
4. **`scripts/ui/hud.gd:125`:** Defer-spawn `arena_stats_panel.gd` alongside `movement_lab.gd` when `"combat_arena"` is present.
5. **`scripts/ui/movement_lab.gd:269`:** Also report `_mouse_on_panel()` to `Game.register_mouse_blocker(&"movement_lab", ...)` (while keeping `hero.mouse_locked` updated so autotests #69 & #72 stay green).
6. **`scripts/actors/hero.gd` & `scripts/actors/monster.gd`:** Add the session-override properties (`attack_damage_mult`, `block_arc_deg`, `move_speed_override`, `monster.attack_damage`, `monster.move_speed`, `last_hit_taken`, `last_hit_dealt`) and wire `reset_arena_stats()` helpers.
7. **`scenes/main.tscn:88`:** Update bottom hint text `F3 perf` → `F3 stats/perf`.

---

## Ordered Implementation Tasks

Each task is scoped to **one session and one PR**, ordered so upstream pose/offset/math dependencies land cleanly before downstream features.

| Order | Task (Covers) | What It Changes | Files | Depends On | Arena Verification | Complexity | Recommended Executor |
| ---: | --- | --- | --- | --- | --- | --- | --- |
| **1** | **Shield Grip & Hand Placement** *(Item 3)* | Offset `[prop_buckler]` outward along its face normal (`~0.05 m`) and center over palm so the left hand sits completely behind the buckler in idle, walk, and block; re-bake `shield_block`. | `config/assets.cfg`, `config/hero_moves.cfg`, `assets/characters/hero/moves.res` | None | `--pose-shots` & `--block-shots` visual check (0 protruding fingers), `--autotest`, `--qa --qa-only=moves,block_matrix`. | **Medium** | **Opus** — *3D bone-local axis tuning and self-clipping trade-offs require visual inspection and judgment.* |
| **2** | **Side-Held Sword Combat Idle & Walk** *(Item 1)* | Author looping `[move_combat_idle]` (sword held out to right-forward side, `+9°` up, `hand.z = 0.13 m`), add loop support to `pose_baker.gd`, bake `moves.res`, switch `hero_combat_idle_clip = "combat_idle"`. | `config/hero_moves.cfg`, `tools/pose_baker.gd`, `config/tuning.tres`, `scripts/core/combat_tuning.gd`, `assets/characters/hero/moves.res` | Task 1 | `--pose-shots` (`combat_front`/`combat_side`), `--autotest` (esp. #123 combat jog `fwd_min > 0.08`), `--qa --qa-only=moves,transitions`, manual idle/walk check. | **Medium** | **Opus** — *Authoring an appealing 3D chibi guard pose with subtle breathing and clean walk upper-body blend requires visual animation judgment.* |
| **3** | **Full Sword Slash Redesign & D2 Wide Finisher** *(Item 2)* | Redesign `sword_cut1`, `sword_cut2`, and `sword_cut3` (`D2` wide `~170°` sweep) from scratch starting from `combat_idle` with seamless chain poses and foot tracks; bake `moves.res`; run `--measure-hits`; add `move_cancel` (`0.40/0.40/0.54`, `G4`); update `sword_lunge_distance[2] = 0.85` & `sword_hitstop[2] = 0.09` (`G2`). | `config/hero_moves.cfg`, `assets/characters/hero/moves.res`, `config/assets.cfg`, `config/tuning.tres`, `scripts/core/combat_tuning.gd`, `scripts/core/autotest.gd` | Task 2 | `--bake-moves --verify` (0 flip warnings), `--measure-hits`, `--autotest` (all combo + hitbox + new `move_cancel` checks), `--qa --qa-only=moves,hits,transitions,inputs`, visual `--qa-only=film` check. | **High** | **Opus** — *Redesigning three 3D IK combo swings with seamless chain transitions, foot-step sync, zero self-clipping, and D2's wide sweep demands heavy animation judgment.* |
| **4** | **Block Angle Check & `120°` Frontal Arc** *(Item 4)* | Center `move_shield_block` at `x = 0.0`, wire `block_arc_deg` (`120.0°` default, `±60°`) as active frontal guard check in `Hero.receive_hit()` while keeping `shield_disc()` for contact/sparks, update `qa_run.gd` `block_matrix` truth check, add `±45°` autotest checks. | `scripts/actors/hero.gd`, `config/tuning.tres`, `scripts/core/combat_tuning.gd`, `config/hero_moves.cfg`, `scripts/core/autotest.gd`, `scripts/core/qa_run.gd` | Task 1 *(+ Lior nod on `120°` vs. pure disc `D1`)* | `--autotest` (`0°`, `±45°` blocked; `100°`, `180°` hit), `--qa --qa-only=block_matrix`, manual angled-swipe test in arena. | **Medium** | **Sonnet** |
| **5** | **Physical Defense & Critical Hits Core Pipeline** *(Items 7 & 8)* | Add `CombatMath.resolve_damage()` (`Crit first → subtract Defense min 1 → Block chip min 0.5`), per-actor `defense`, `shield_defense_bonus` (`+4` arena), `crit_rate` (`0.03`), `crit_damage` (`1.25`), and `last_hit_taken`/`last_hit_dealt` on `Hero` & `Monster`; roll crits on monsters too; expand `HitInfo`; add deterministic autotest checks. | `scripts/actors/combat_math.gd`, `scripts/actors/hit_info.gd`, `scripts/actors/hero.gd`, `scripts/actors/monster.gd`, `scripts/core/combat_tuning.gd`, `config/tuning.tres`, `scripts/core/autotest.gd` | Task 4 | `--autotest` (deterministic checks at `0%` & `100%` crit, min-1 floor, shield DEF bonus armed vs. unarmed, monster critting hero), manual arena fight check. | **Medium** | **Sonnet** |
| **6** | **Subtle `"Blocked"` Popup & Crit Number Polish** *(Items 5 & 8 visuals)* | Add `Fx.blocked()` (`"Blocked"`, cool silver-blue, `0.68×` scale, `0.55 s`, gentle `0.15` pop, above hero head) reusing `Fx`'s `Label3D` pool (`NUMBER_POOL 14 -> 20`); refine crit numbers (`1.20×` scale, `0.80 s`, `0.35` pop, warm amber-orange for enemy crits on hero). | `scripts/core/fx.gd`, `scripts/actors/hero.gd`, `scripts/core/autotest.gd` | Task 5 | `--autotest` (block emits `"Blocked"` label; hero & monster crits render styled numbers), manual visual check at `9.4 m` camera zoom. | **Low** | **Sonnet** |
| **7** | **Arena Live Stats & Tuning Side Panels (`F3`)** *(Item 9)* | Build arena-only `scripts/ui/arena_stats_panel.gd` (left Hero panel, right Perf+Enemy panel, live readouts incl. last hit & anim state, instant session-only sliders/steppers, `[Reset Defaults]`, never saves to disk), add shared `Game.register_mouse_blocker()` so `F1` & `F3` coexist, wire `KEY_F3` and update `main.tscn` hint. | `scripts/ui/arena_stats_panel.gd` (new), `scripts/core/arena.gd`, `scripts/core/game.gd`, `scripts/ui/hud.gd`, `scripts/ui/movement_lab.gd`, `scripts/actors/hero.gd`, `scripts/actors/monster.gd`, `scenes/main.tscn`, `scripts/core/autotest.gd` | Tasks 4 & 5 | `--autotest` (toggle F3, live edits change damage/crit/block/speed immediately, Reset restores defaults, `tuning.tres` unchanged, disabled outside arena), manual interactive fight while F3 is open. | **Medium** | **Sonnet** |
| **8** | **Hero Outfit Visual Redesign** *(Item 6)* | Execute approved outfit path: **Path A (0 credits, recommended)** repaint `hero.glb` texture (weathered ivory surcoat, slate-indigo pants/cuffs, tan leather belt/boots, crimson scarf) + update `portrait_knight_*.png` collars & `hud.gd` fallback; or **Path B (Meshy credits)** new mesh + rig + clip retargeting. | `assets/characters/hero/hero.glb`, `assets/portraits/portrait_knight_*.png`, `scripts/ui/hud.gd`, *(if Path B: `assets/SOURCES.md`)* | Lior approval of outfit brief & Path A vs. B | Visual `F12` / `--pose-shots` lineup next to every cultist & `Bell Warden` on `floor_dusk.png`, `--autotest`, PR #14 `model_report.gd` (`≤12k` tris, 1 material, 1024 tex). | **Medium** *(Path A)* / **High** *(Path B)* | **Opus** — *Art-direction execution, visual contrast checking against all dark enemies on dusk floors, and (if Path B) rig/clip retargeting require aesthetic judgment.* |
