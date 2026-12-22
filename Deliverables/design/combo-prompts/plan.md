# TERA-Style Combo Chain Prompts — Design & Engineering Plan

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-22
- **Status:** Design plan only — **no game code edited, no `git` run, no Godot launched.**
- **Parallel branch note:** `claude/playtest-dec22` (`AGENT_NOTES.md`, `20261222-165902-claude-playtest-dec22`) is actively building the new key layout (Guardian: `RMB` Guard, `Space` Shield Bash with `3.0 s` window, `MMB` wheel click Step Back; Duelist: `RMB` Roll, `Space` Leaping Slash; `Q`/`E`/`R` class skills; `Shift` Quickening) and plain starting sword. This plan cites current `main` symbols accurately while designing directly for that new key layout.
- **Canon sources:** `scripts/actors/hero.gd`, `scripts/ui/hud.gd`, `scripts/core/controls.gd`, `scripts/core/camera_rig.gd`, `scripts/core/combat_tuning.gd`, `scripts/core/game.gd`, `scripts/actors/special_arcs.gd`, `config/hero_moves/{guardian,duelist}.cfg`, `docs/DECISIONS.md` (`D73`, `D109`, `D113`, `D114`, `D120`, `D122`, `D133`, `D135`, `D136`), `docs/PERF_BUDGET.md`, `Deliverables/design/tera-camera/plan.md`.

---

## 1. Overview & Design Goals

In combat, Hakuyō already rewards chaining skills together (fast `F5` entry on `Q` after the last combo hit or `E`, halved `R` cooldown in the same window, and Guardian Shield Bash after a block). Today, players only see `"Ready FAST"` or `"NOW!"` as tiny text in the top-left HUD (`hud.gd:327–337`), which forces their eyes away from the fight.

**Goal:** Add a **TERA-style reactive chain prompt** — a crisp skill-icon popup near the hero (or above the skill bar) that appears whenever a chain window opens, shows the keybind dynamically, and drains linearly over the remaining window.

### Core Design Rules
1. **Always show the prompted skill even when on cooldown.** If the recommended skill is on CD, the icon still pops up **greyed out with a radial sweep and remaining time (`%.1f` s)**. Players build reliable muscle memory and immediately know whether a follow-up will come off cooldown in time.
2. **Reuse existing hero windows.** Zero duplicate timers for `Q` fast-entry (`_q_window`) or Shield Bash (`_bash_window`).
3. **Clean across both cameras.** Works comfortably in the default **Isometric** camera and in the **TERA over-the-shoulder (`V`, D133)** camera without overlapping the reticle, the hero, boss bars, or damage numbers.
4. **Live keybinds & 14-icon ready.** Keycaps read directly from `InputMap` (never hard-coded strings). Icons map by stable skill ID to the 14-icon set being drawn separately (`Deliverables/astra/37-skill-icons/`), with a lightweight procedural vector fallback so implementation can ship before the icon pack merges.
5. **Zero 3D cost & zero per-frame allocations.** Pure 2D `CanvasLayer` (`HUD`, layer `10`), strictly inside `docs/PERF_BUDGET.md`.

### Active Key Layout (Target — `claude/playtest-dec22`)

| Class | Basic Combo | Guard / Evade | Reactive / Class Skills | Buff |
| --- | --- | --- | --- | --- |
| **Guardian** (pike + shield) | `LMB` Thrust (3 hits: `knight_jab1–3`) | `RMB` Guard · `MMB` (wheel click) Step Back | `Space` Shield Bash (`3.0 s` after block) · `Q` Shieldquake · `E` Breakthrough · `R` Guardian's Roar | `Shift` Quickening |
| **Duelist** (two swords) | `LMB` Blade Combo (3 cuts: `twin_cut1, twin_cut2, twin_cut4`, D135) | `RMB` Roll (2 charges) | `Space` Leaping Slash · `Q` Crystal Flurry · `E` Passing Cut · `R` Blade Spiral | `Shift` Quickening |
| **Wanderer** (bare fists) | `LMB` Fist Combo (3 punches) | `Space` / Roll (unclassed) | *(None — chain prompts never show)* | *(None)* |

*(Note: on current `main` prior to `playtest-dec22`, `class_skill` is bound to `KEY_C`, `dash` to `KEY_SPACE`, and `bash_window` defaults to `0.8 s`. Using `Controls.key_label(action)` guarantees the prompt always matches whichever bindings are active.)*

---

## 2. Chain Roster, Exact Triggers, Windows & Priority

### Complete Chain Table

| # | Status | Class | Trigger Event | Recommended Prompt | Keycap | Window Source & Duration | Benefit in Combat | On-Cooldown Behaviour |
| :-: | :-: | --- | --- | --- | :-: | --- | --- | --- |
| **1a** | Mandatory | Guardian | Last combo hit (`knight_jab3`, `combo_index == 2`) reaches impact / finishes | **Shieldquake** (`&"shieldquake"`) | `Q` | `hero._q_window` (`Game.tuning.q_fast_entry_window` = **`0.8 s`**) | Fast `F5` entry (`1.0×` speed, skips preparation) | Greyed + radial sweep + `counter_cd` (`%.1f`) |
| **1b** | Mandatory | Duelist | Last combo hit (`twin_cut4`, `combo_index == 2`, D135) reaches impact / finishes | **Crystal Flurry** (`&"crystal_flurry"`) | `Q` | `hero._q_window` (`Game.tuning.q_fast_entry_window` = **`0.8 s`**) | Fast `F5` entry (`1.0×` vs slow `0.6×`) + halved CD (`_reward_combo()`) | Greyed + radial sweep + `crescent_cd` (`%.1f`) |
| **2a** | Mandatory | Guardian | `E` Breakthrough finishes 3rd thrust (`_skill_stage >= 3`, `F22` in `_rush_follow_through()`; cancelable into `Q` from `F24`) | **Shieldquake** (`&"shieldquake"`) | `Q` | `hero._q_window` (**`0.8 s`**) | Fast `F5` entry right after gap-close | Greyed + radial sweep + `counter_cd` (`%.1f`) |
| **2b** | Mandatory | Duelist | `E` Passing Cut finishes 2nd cut (`_skill_stage >= 2`, `F13` in `_rush_follow_through()`; cancelable into `Q` from `F13`) | **Crystal Flurry** (`&"crystal_flurry"`) | `Q` | `hero._q_window` (**`0.8 s`**) | Fast `F5` entry (`1.0×`) right after gap-close | Greyed + radial sweep + `crescent_cd` (`%.1f`) |
| **3** | Mandatory | Guardian | Hit stopped by raised Kite Shield in `_block_hit()` where `guard_meter > 0.001` (not broken) | **Shield Bash** (`&"shield_bash"`) | `Space` | `hero._bash_window` (`flow.bash_window` = **`3.0 s`**, raised from D136 `0.8 s` by `playtest-dec22`) | Stuns (`0.6 s`) + shield/pike counter (`12 + 20`) | Greyed + radial sweep + `bash_cd` (`%.1f`). **Flips lit mid-window if `bash_cd` finishes while `_bash_window > 0`!** |
| **4** | **Proposed A** | Both | Same `_q_window > 0` as Chains 1 & 2, **ONLY when `Q` is on cooldown AND `R` is castable** | **Guardian's Roar** / **Blade Spiral** (secondary `48×48` tile, `"½ CD"` tag) | `R` | `hero._q_window` (**`0.8 s`**) | Already coded (`hero.gd:813, 1307`): cuts `R` CD **`8 s → 4 s`** (D113) | Never shows greyed — hidden whenever `R` is on CD or Duelist MP `< flow.spin_cost` |
| **5** | **Proposed B** | Guardian | Shield Bash (`Space`) lands its pike hit (`_skill_stage == 2`, `BASH_PIKE_FRAME = F19` in `_tick_bash()`) | **Shieldquake** (`&"shieldquake"`) | `Q` | Calls `_arm_q_fast_entry()` (**`0.8 s`**) *(new 1-line hook)* | Completes the 3-beat TERA Guardian counter: `Block → Space → Q` | Greyed + radial sweep + `counter_cd` (`%.1f`) |
| **6** | **Proposed C** | Duelist | Leaping Slash (`Space`) lands (`LEAP_LAND_FRAME = F33` in `_tick_leap()`, `knockback = 3.0`) | **Passing Cut** (`&"passing_cut"`) | `E` | New prompt-only `_leap_chain_window` (**`0.8 s`**) | Visual nudge to dash straight back into melee after landing push → sets up `E → Q` | Greyed + radial sweep + `rush_cd` (`%.1f`) |

### Detailed Notes on Triggers & Edge Cases

1. **Mandatory Chains 1 & 2 (Fast `Q`)**
   - `Hero._arm_q_fast_entry()` (`hero.gd:1139`) is already called at the exact right moments:
     - `_tick_attack()` line 1526 (last combo hit reaches `attack_times(i)[0]`)
     - `_finish_pause()` line 1555 (last combo hit exits)
     - `_land_hit()` line 1858 (`hit.is_finisher`)
     - `_rush_follow_through()` line 2599 (Guardian Breakthrough `_skill_stage >= 3`) & line 2610 (Duelist Passing Cut `_skill_stage >= TWIN_RUSH_HITS.size()`)
   - The prompt reads `hero._q_window` directly via a getter. Wait-free, zero drift between prompt and gameplay window.
   - Because `Hero._q_window` is armed even if `Q` is on cooldown, the greyed-out `Q` tile naturally shows with remaining seconds (`counter_cd` for Guardian, `crescent_cd` for Duelist).

2. **Mandatory Chain 3 (Guardian Block → Shield Bash)**
   - Triggered inside `Hero._block_hit()` (`hero.gd:1994`) only when `guard_meter > 0.001` (a Guard Break calls `_break_guard()` and sets `_bash_window = 0.0`).
   - Raising Guard (`_enter_block()`) clears `_q_window` (per `D109`: blocking never arms fast `Q`), so there is zero confusion between `Q` and `Space` after a block.
   - **Mid-window CD transition:** Because the new `bash_window` (`3.0 s`) equals `bash_cd` (`3.0 s`), blocking shortly after a previous Shield Bash will often leave `bash_cd > 0` initially and finish *before* `_bash_window` expires. The tile must stay visible greyed out, count down `bash_cd`, and flip cleanly to lit + `"COUNTER"` with a brief scale pop the moment `bash_cd` reaches `0.0`.
   - **Coexistence with world feedback:** Keep `special_arcs.gd` `_ready_glint()` (gold shield rim glint + closing ground ring at the feet). The 2D prompt complements it when the hero's back occludes the shield (especially in TERA OTS view) or when `bash_cd > 0` needs a numeric timer.

3. **Proposed Additional Chains (Restrained, High-Value)**
   - **Proposed A (`Combo 3 / E → R`, Secondary Tile):** Both classes *already* get half-cooldown `R` (`8 s → 4 s`) inside `_q_window` (`hero.gd:813, 1307`). Showing a smaller `48×48` `R` tile (`"½ CD"` tag) `8 px` right of `Q` **only when `Q` is on CD and `R` is castable** gives players a smart fallback without cluttering the normal `Q` prompt or putting two greyed tiles on screen.
   - **Proposed B (Guardian `Shield Bash → Q`):** One-line call to `_arm_q_fast_entry()` when Shield Bash's pike beat fires (`_skill_stage == 2`, `BASH_PIKE_FRAME = F19`). Ties the Guardian's defensive counter directly into Shieldquake for a chunky `RMB → Space → Q` flow.
   - **Proposed C (Duelist `Leaping Slash → E`):** Leaping Slash lands with `knockback = 3.0`, pushing enemies past blade reach (`0.78 m`). A lightweight prompt-only `_leap_chain_window` (`0.8 s`, zero extra damage or speed bonus) highlights `E` Passing Cut to snap right back in and naturally chain `Space → E → Q`.

### Priority Order (Single Primary Source at Any Moment)
When two chain windows happen to overlap:
1. **`Shield Bash`** (`_bash_window > 0` — Guardian urgent defensive counter)
2. **`Fast-Q`** (`_q_window > 0` — plus conditional Secondary `R` if `Q` is on CD and `R` is castable)
3. **`Leaping Slash → E`** (`_leap_chain_window > 0`, Duelist only)

### Explicit Non-Chains (Anti-Clutter Guardrails)
Never show chain prompts for:
- Basic `LMB` combo hits (`1 → 2 → 3`)
- `Shift` Quickening (`60 s` cooldown tactical buff — player's call, not a combo link)
- Pure evades (`RMB` Duelist Roll, `MMB` Guardian Step Back)
- Any Wanderer bare-fists state (`role == Role.FISTS`)

---

## 3. Screen Placement & Dual-Camera Rules

All rendering lives on the existing `HUD` (`CanvasLayer`, layer `10`, `1920×1080` virtual base with `canvas_items` stretch). Icons remain razor-sharp even on **Low** quality (`0.75` 3D render scale) and add **0** 3D draw calls.

### Mode 1 — Near Hero (Default, TERA-Style: `chain_prompt_mode = "hero"`)

| Camera | Anchor & Offset (`1920×1080` Canvas) | Rationale & Safety Rules |
| --- | --- | --- |
| **TERA Over-the-Shoulder (`Game.is_ots() == true`)** | **Fixed screen position:** primary tile center at **`viewport_center + (+116, +42)` px** → `(1076, 582)` at 1080p | Right and slightly below `_reticle` (`(960, 540)`). Hero sits slightly left of center due to `ots_shoulder_x = 0.32`. A fixed screen anchor eliminates orbit/mouse-look jitter and ignores `screen_door` wall dithering. |
| **Isometric (`Game.is_ots() == false`, default)** | **World-tracked, damped:** unproject `hero.get_global_transform_interpolated().origin + Vector3(0, 0.95, 0)`, offset **`(+86, -18)` px**, smooth-damped by `1.0 - exp(-18.0 * real_dt)` | Sits cleanly upper-right of the `~118 px` chibi hero, clear of overhead rising damage numbers. Constant pixel size regardless of ISO zoom (`4.0–14.8 m`). Guarded against `cam.is_position_behind(anchor)` (falls back to clamped last position / screen center). |

- **Isometric Safe-Clamp Rect (`1920×1080`):** Clamp primary tile center to **`x ∈ [160, 1760]`**, **`y ∈ [220, 880]`** (shrunk on right by `56 px` when Secondary `R` tile is visible) so it never covers:
  - Top-left hero portrait/HP/Guard/Shiori frame (`x ≤ 592, y ≤ 212`)
  - Top-center monster/boss bar & weapon awakening banner (`y ≤ 208`)
  - Right combo counter (`x = 1560, y = 360`)
  - Bottom skill bar (`y ≥ 920`) and hint line

### Mode 2 — Above Skill Bar (`chain_prompt_mode = "bar"`)
- Fixed bottom-center anchor at **`(960, 845)`** in `1920×1080` coordinates (same in both ISO and OTS).
- Sits cleanly above the planned skill bar (`y ≈ 920–1020`) and well below the OTS crosshair (`y = 540`).

### Mode 3 — Off (`chain_prompt_mode = "off"`)
- Hides the widget completely and skips redraws/unprojection math.

### Accessibility / Text-Size Scaling (`D73`)
- Keycap text and cooldown digits scale cleanly with the planned `100 / 125 / 150%` UI text-size setting; tile box grows modestly from `64×64` to `72×72` at `150%` so numbers never clip the rim.

---

## 4. Visual Design, Size & 14-Icon Integration

### Layout & Dimensions
```text
        [  FAST  ]                  (11 px micro-tag pill on top rim)
     +--------------+   +----------+
     |              |   |  ½ CD    |
     |   56 × 56    |   |  40 × 40 |  <- Secondary R tile (only when Q on CD & R ready)
     |  Skill Icon  |   |   Icon   |     48 × 48 outer box, 8 px gap, bottom-aligned
     |   [ 1.4 ]    |   |          |  <- Cooldown text centered when CD > 0
     +----======----+   +----------+
     |████████████  |   <- 4 px bottom window drain bar (100% -> 0%)
         [  Q  ]        <- Keycap pill centered on bottom rim (live from InputMap)
```

- **Primary Tile:** `64 × 64 px` rounded container (`Color(0.12, 0.07, 0.14, 0.90)`, corner radius `8 px`, `56 × 56 px` icon inset).
- **Secondary Tile (`R`):** `48 × 48 px` rounded container (`40 × 40 px` icon inset), `8 px` right of Primary, bottom-aligned.

### Tile States

| State | Icon Tint | Rim & Accent | Overlay / Readout |
| --- | --- | --- | --- |
| **Ready (Fast-Q / Chain)** | Full color `(1, 1, 1, 1)` | `3 px` pulsing rim: **Guardian gold** `#FFD65A` · **Duelist pale-cyan** `#DCF8FF` | Top tag `"FAST"` (or `"CHAIN"` for `E`), bright keycap pill |
| **Ready (Shield Bash)** | Full color `(1, 1, 1, 1)` | `3 px` urgent gold `#FFE066` + `2 px` soft outer halo | Top tag `"COUNTER"`, keycap `"SPACE"` |
| **Ready (Secondary `R`)** | Full color `(1, 1, 1, 1)` | `2 px` rim matching class accent | Top tag `"½ CD"`, keycap `"R"` |
| **On Cooldown** | Desaturated grey `Color(0.45, 0.45, 0.50, 0.72)` | `2 px` muted slate `#666A78` (no pulse/halo) | Dark clockwise radial sweep (`Color(0.06, 0.04, 0.09, 0.62)`) + bold white `%.1f` (`24 px`, `5 px` dark outline) + keycap dimmed to `50%` alpha |
| **Low MP (edge case)** | Cool blue-grey dim | `2 px` slate `#5A6480` | `"MP"` micro-label instead of timer *(note: Secondary `R` normally hides when uncastable)* |

- **Window Drain Bar:** `4 px` tall inside the bottom border, shrinking linearly `100% → 0%` over the active window (`0.8 s` or `3.0 s`). Shifts from class accent to bright amber-white during the final `0.25 s`.

### 14-Icon Integration (`Deliverables/astra/37-skill-icons/`)
- Use a data-driven `SKILL_ICONS` dictionary keyed by stable skill IDs:
  - `&"shieldquake"`, `&"breakthrough"`, `&"guardians_roar"`, `&"shield_bash"`
  - `&"crystal_flurry"`, `&"passing_cut"`, `&"blade_spiral"`, `&"leaping_slash"`
- Preloaded once in `_ready()` from `res://assets/ui/skills/<id>.png` (`ResourceLoader.exists()` guard).
- **Procedural fallback:** While pack 37 is still being drawn or if a PNG is missing, `_draw()` renders a clean flat class-tinted monogram glyph (`Q`, `E`, `R`, shield-burst chevron) so development and autotests are never blocked.

---

## 5. Animation & Hide Lifecycle (Real-Time Clock)

Driven strictly by real-time `dt` from `HUD._process()` (`Time.get_ticks_usec()`), **never** game time, so `50–90 ms` combat hit-stop never freezes a popup animation.

| Phase | Duration | Visual Curve |
| --- | :---: | --- |
| **Pop-In** | `0.09 s` | Scale `0.78 → 1.08 → 1.00`, alpha `0.0 → 1.0`, crisp rim flash `0.12 s` |
| **Active Idle** | While window open | Rim alpha pulse `0.88–1.0` at `4.5 Hz` (quickens to `8.0 Hz` in the final `0.35 s` of Shield Bash's `3.0 s` window); continuous drain bar |
| **Cooldown → Ready Flip** | `0.10 s` | Grey tint & radial sweep clear immediately, scale bumps `1.00 → 1.14 → 1.00`, rim flash triggers |
| **Consumed (Success)** | `0.11 s` | Triggered by `hero.chain_prompt_consumed`: bright rim flare, scale `1.00 → 1.18`, alpha `1.0 → 0.0`, then hide |
| **Window Expired** | `0.12 s` | Clean shrink-fade: scale `1.00 → 0.90`, alpha `1.0 → 0.0`, then hide |
| **Hard-Cleared** | `0.05 s` (or instant on class switch) | Immediate cancel on `State.HURT`, `State.GUARD_BREAK`, `State.DEAD`, `switch_class()`, raising Guard (`_enter_block()` clears `_q_window`), starting next basic attack (`_start_attack()`), or dodging (`_start_dash()` / `_backstep()`) |
| **Replaced** | Instant | If `Shield Bash` preempts `Fast-Q`, swap icon/state immediately and replay the `0.09 s` Pop-In |

- **UI Suppression:** Hidden (zero draws) whenever `get_tree().paused`, `hero.state == Hero.State.DEAD`, or any arena debug panel (`F1`, `F3`, `T`) is visible — matching `_shiori_frame` in `hud.gd:409`.

---

## 6. Settings Toggle & Persistence

Reuse the existing `user://settings.cfg` already owned by `CameraRig` (`camera_rig.gd:35`):

```ini
[ui]
chain_prompt_mode="hero"  ; "hero" (default) | "bar" | "off"
```

- **`Game` property & helper:** `var chain_prompt_mode := "hero"` and `func set_chain_prompt_mode(mode: String) -> void` (validates value, saves to `user://settings.cfg` when `not automated`, emits `note_posted`).
- **Automated runs (`Game.automated == true`):** Always default to `"hero"` unless overridden by test code, and never write `user://settings.cfg`.
- **UI exposure:**
  - **Now (Arena):** Add one cycle button (`Chain Prompt: Hero / Bar / Off`) in `ArenaStatsPanel` (`F3`).
  - **Later (Campaign Settings Menu):** Dropdown beside text size and high-contrast telegraphs (`D73`).
  - **Help (`H`):** Add one line in `ControlsPanel.groups()` noting the toggle.

---

## 7. Performance Budget Analysis (`docs/PERF_BUDGET.md`)

- **3D draw calls added:** **`0`** (pure 2D `CanvasLayer` overlay).
- **3D triangles added:** **`0`**.
- **Per-frame allocations:** **`0`** (`StyleBoxFlat` styles, `Texture2D` references, and radial polygon scratch `PackedVector2Array` allocated once in `_ready()`).
- **Idle CPU cost:** `< 0.005 ms` (early-out when no window is active and fade complete; `visible = false`, `0` 2D draw calls).
- **Active cost:** `1–2` UI draw calls; `queue_redraw()` fires only when a displayed value changes (cooldown tenth-of-a-second, drain bar > `1 px`, animation phase active, or moved > `0.5 px`). Estimated `< 0.05 ms` CPU on Intel UHD Low.

---

## 8. Implementation Map (Exact Files & Functions)

*(Note: `claude/playtest-dec22` is currently editing `hero.gd`, `controls.gd`, and `controls_panel.gd`; integrate this feature in a fresh branch after `playtest-dec22` merges.)*

| File | Exact Changes |
| --- | --- |
| `scripts/actors/hero.gd` | Add `signal chain_prompt_consumed(skill_id: StringName)`. Add read-only getters: `q_window_left() -> float`, `q_window_frac() -> float`, `bash_window_left() -> float`, `skill_cd_left(skill_id: StringName) -> float`, `chain_prompt_snapshot() -> Dictionary` (returns `{primary_id, action, tag, window_left, window_max, cd_left, cd_max, ready, mp_ok, secondary}` or `{}`). Emit `chain_prompt_consumed` inside `_try_aegis_impact()`, `_start_skill(false)` (Flurry), `_try_bash()`, `_try_roar()`, `_try_sweep()`, and (if Proposed C adopted) `_start_skill(true)` (Passing Cut). Optional 1-line hooks: `_arm_q_fast_entry()` in `_tick_bash()` (Proposed B); `_leap_chain_window` in `_tick_leap()` (Proposed C). |
| `scripts/ui/chain_prompt.gd` *(new)* | `class_name ChainPrompt extends Control` — tile drawing, radial CD sweep, window drain bar, `SKILL_ICONS` preload + procedural monogram fallback, ISO/OTS/Bar positioning with safe-rect clamp, Pop-In/Ready-Flip/Consume/Expire animation clock, `tick(hero: Hero, dt: float, suppressed: bool)`. |
| `scripts/ui/hud.gd` | Add `var _chain_prompt: ChainPrompt`, instantiate in `_ready()` (sibling of `_reticle` on `root`, `mouse_filter = MOUSE_FILTER_IGNORE`), connect `hero.chain_prompt_consumed` in `_bind()`, call `_chain_prompt.tick(hero, dt, f3_open)` in `_process()`. |
| `scripts/core/controls.gd` | Add `static func key_label(action: StringName) -> String` reading the first bound event in `InputMap.action_get_events(action)` (formats physical keys as `"Q"`, `"SPACE"`, `"SHIFT"`, and mouse buttons as `"LMB"`, `"RMB"`, `"MMB"`). |
| `scripts/core/game.gd` | Load/save `[ui] chain_prompt_mode` in `user://settings.cfg`; expose `chain_prompt_mode` and `set_chain_prompt_mode(mode)`. |
| `scripts/ui/arena_stats_panel.gd` | Add compact cycle button for `Hero / Bar / Off` (and note `f3_open` hides prompt as usual while open). |
| `scripts/ui/controls_panel.gd` | Add one row documenting chain prompts and their toggle. |
| `tools/class_check.gd` | Add headless logic tests #1–#7 below. |
| `tools/view_check.gd` | Add windowed camera/placement checks #8–#9 below. |

---

## 9. Verification & Test Cases

### Headless Logic Checks (`tools/class_check.gd`)
1. **Guardian Thrust 3 → `Q` Shieldquake:** After `knight_jab3` hits, `chain_prompt_snapshot()` returns `primary_id == &"shieldquake"`, `ready == true`, `window_max == 0.8`. Wait `0.85 s` → returns `{}`. Firing `Q` emits `chain_prompt_consumed(&"shieldquake")` and clears snapshot.
2. **Guardian `E` Breakthrough → `Q` Shieldquake:** After 3rd thrust (`_skill_stage >= 3`), snapshot returns `&"shieldquake"`; verify `Q` fast-entry (`q_entry_frame == 5.0`) consumes it.
3. **Duelist Hit 3 & `E` Passing Cut → `Q` Crystal Flurry:** Both `twin_cut4` finisher and `twin_impact` 2nd cut return `primary_id == &"crystal_flurry"` with `window_max == 0.8`.
4. **Cooldown-Greyed Display + Secondary `R`:** Set `crescent_cd = 2.0`, arm `_q_window`: snapshot still returns `&"crystal_flurry"` with `ready == false`, `cd_left ≈ 2.0`. With `r_cd == 0.0` and `mp >= 9`, `secondary` contains `&"blade_spiral"` (`tag == "½ CD"`). Set `r_cd = 4.0` → `secondary` is `{}` (never two greyed tiles).
5. **Guardian Block → Shield Bash (`3.0 s`) + Mid-Window CD Flip:** Block a hit with `bash_cd = 1.0`: snapshot immediately returns `&"shield_bash"`, `ready == false`, `cd_left ≈ 1.0`, `window_left ≈ 3.0`. Tick `1.1 s` → snapshot stays active with `ready == true`, `cd_left == 0.0`, `window_left ≈ 1.9`.
6. **Hard-Clear & Wanderer Suppression:** Active prompt clears immediately on Guard Break, `State.HURT`, `State.DEAD`, `switch_class()`, raising Guard (`_enter_block()`), and stays `{}` for Wanderer (`Role.FISTS`).
7. **Settings Toggle:** Setting `Game.chain_prompt_mode = "off"` hides `_chain_prompt` and skips updates even while `_q_window > 0`.

### Windowed Placement & Perf Checks (`tools/view_check.gd` & `stress_test.gd`)
8. **Isometric Framing:** Trigger prompt at default zoom (`8.272 m`) and Boss 1 zoom (`14.8 m`), standing at center and all 4 arena corners → tile stays inside safe rect `[160..1760, 220..880]` and never clips screen edges or overlaps top bars.
9. **TERA OTS (`V`) & `"bar"` Mode:** Toggle `V`, trigger prompt → tile sits at `center + (+116, +42)` with zero overlap on `_reticle`. Switch `chain_prompt_mode = "bar"` → tile anchors at `(960, 845)` in both cameras.
10. **Low-Quality Perf Gate (`stress_test.gd`):** 8 enemies + Hero + Shiori on Low with an active chain prompt stays `>= 60 FPS` and adds `0` 3D draw calls vs baseline.

---

## 10. Open Points (for Lior)

1. **Proposed Chains B & C:** Confirm whether to add Guardian `Shield Bash → Q Shieldquake` (1-line `_arm_q_fast_entry()` hook on pike hit) and Duelist `Leaping Slash → E Passing Cut` (prompt-only `0.8 s` gap-close suggestion).
2. **Secondary `R` visibility:** Currently planned to appear **only when `Q` is on cooldown and `R` is ready** (cleanest UI). Alternative: always show `R` beside `Q` during `_q_window` so players always remember the half-CD option.
3. **Final screen offsets:** Confirm by eye during playtest whether OTS `(+116, +42)` px and ISO `(+86, -18)` px feel ideal in both the `9×9 m` arena and the `16×16 m` Boss 1 arena.
4. **Final `InputMap` action names from `claude/playtest-dec22`:** Match `Controls.key_label()` to whatever action names `playtest-dec22` finalizes for Guardian `Space` Shield Bash / `MMB` Step Back and Duelist `Space` Leaping Slash / `RMB` Roll.
5. **World glint pairing for `3.0 s` Shield Bash:** Decide whether `special_arcs._ready_glint()` stays bright for the full `3.0 s` window alongside the 2D prompt or softens after the first `1.0 s` so the ground stays calm during longer waits.
