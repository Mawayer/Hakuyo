# Implementation Plan: K Skill Window & Quickening (`Shift`)

**Status:** Plan only (no code edits). Targets `main` (`718d64d`) **stacked immediately after PR #83 (`claude/skill-bar-prompts`)**, which lands `SkillBar`, `assets/ui/skills/*.png` (Pack 37), `Controls.key_label()`, `speed_burst` (`KEY_SHIFT`), and `Hero.skill_cd_left()` / `skill_usable()`. Line numbers below cite `main` and mark `[PR83]` where PR #83 adds or shifts the code. Per D145, each implementation PR also updates the game-bible chapters it touches (`03`, `08`, `09`, `12`, `13`) and `docs/DECISIONS.md`.

---

## 1. K Skill Window (TERA-Style) — Size: **Medium** (1 PR after PR #83)

### Visual Design (Pack 38 Look + Pack 37 Icons)
- **Canvas & typography:** `1920 × 1080` logical space (`canvas_items` + `keep`), font `Bitter.ttf` (`600` body / `790` headers, SIL OFL 1.1 kept alongside), nine-sliced Pack 38 art (`panel.png` / `strap.png` 60 px margin; `well.png` 34 px).
- **Palette (Pack 38 `hud38/hud.gd:14–23`):** modal scrim `#0C0D1AC9`, dark tag fill `#17141D`, stitch dividers `#916640`, headings/names `#FFF2D5` (`PAPER`), descriptions `#D0BFAD` (`MUTED`), unlock tags & active keycaps `#EDC083` (`GOLD`), locked text `#92919B` (`DIM`), MP cost `#ACDDEB` (`AQUA`), Quickening footer `#7CC2FF` (cool cerulean matching the blue buff glow).
- **Layout (`1058 px` wide, vertically centred, simple vertical list — no skill tree):**
  - **Header (`128 px`):** `85×85` hero portrait (`portrait.png`), `"<Class> skills"` (`37 pt` bold), subtitle (`"Current class · Arena loadout"` or `"Level N · Campaign"`), and top-right `Close  [<K>]` `strap` button (dynamic key label, hover tint `#E6BF7930`).
  - **Class skill rows (`91 px` each, alternating `rgba(255,255,255,0.032)` stripes, 1 px `#916640` dividers):**
    - `70×70` Pack 37 icon (`assets/ui/skills/<id>.png`; Pack 38 `fists.png`/`roll.png` for Wanderer). Locked rows draw desaturated/dimmed (`Color(0.54,0.54,0.56)` via Pack 38 `spent.png` or simple desaturate shader) with `40×40` `lock.png` padlock centred over it.
    - **Left text (`430 px`):** Skill name (`24 pt` bold) + one plain sentence (`19 pt`, including combo-chain note where relevant).
    - **Reserved glyph bay (`140 px` wide, right of description):** intentionally empty today (no placeholder text or unbuilt buttons); keeps row geometry fixed when Phase 4 adds 1–2 small glyph tweak pips per skill.
    - **Right meta (`190 px`):** Unlocked shows CD/cost (`Basic`, `Hold`, `5.0 s`, `9 MP / 8 s (4 s)`). Locked shows `Locked` (`DIM`) over the unlock condition (`Complete Quest 2` / `Reach Level N`, `GOLD`).
    - **Keycap (`82×28`):** `#17141D` box with `1.5 px` `#916640` border, live text from `Controls.key_label(action)`.
  - **Footer (`80 px`, below `#916640` rule):** Shared **Quickening** row (`46×46` `quickening.png`, `"+30% attack speed for 30 s"`, `"60 s CD"` or `"Locked · Complete Quest 2"` on Wanderer, plus reserved glyph bay and live `[SHIFT]` keycap).

### Skill Catalog Rows (All 16 Entries)
| Class | Skill ID | Display Name | Action | Base CD / Cost | Default Unlock (D120/D122) |
| --- | --- | --- | --- | --- | --- |
| Wanderer | `fist_combo` | Fist Combo | `attack` | Basic | Start |
| Wanderer | `wanderer_roll` | Roll | `dash` | `4.5 s` | Start |
| Guardian | `thrust` | Thrust | `attack` | Basic | Quest 2 (Pine Shore Shrine) |
| Guardian | `guard` | Guard | `block` | Hold (Guard meter) | Quest 2 |
| Guardian | `step_back` | Step Back | `step_back` | `5.0 s` | Quest 2 |
| Guardian | `shield_bash` | Shield Bash | `class_skill` | `6.0 s` (after block) | Quest 2 |
| Guardian | `shieldquake` | Shieldquake | `crescent` | `5.0 s` | Quest 2 |
| Guardian | `breakthrough` | Breakthrough | `counter` | `5.0 s` | Quest 2 |
| Guardian | `guardians_roar` | Guardian's Roar | `skill_r` | `8.0 s` (`4.0 s` chain) | Quest 2 |
| Duelist | `blade_combo` | Blade Combo | `attack` | Basic | Quest 2 |
| Duelist | `dash` | Dash | `roll` | `4.5 s` (2 charges) | Quest 2 |
| Duelist | `leaping_slash` | Leaping Slash | `class_skill` | `10.0 s` | Quest 2 |
| Duelist | `crystal_flurry` | Crystal Flurry | `crescent` | `8.0 s` (½ on combo) | Quest 2 |
| Duelist | `passing_cut` | Passing Cut | `counter` | `3.0 s` | Quest 2 |
| Duelist | `blade_spiral` | Blade Spiral | `skill_r` | `9 MP · 8.0 s` (`4.0 s`) | Quest 2 |
| Shared | `quickening` | Quickening | `speed_burst` | `60.0 s` (`30 s` active) | Quest 2 (Guardian & Duelist) |

### New Scripts & Assets
- `scripts/core/skill_catalog.gd` (`class_name SkillCatalog`): static metadata table above + helpers `skills_for_role(role)` and `format_meta(id, flow)`.
- `scripts/ui/skill_window.gd` (`class_name SkillWindow extends CanvasLayer`, `layer = 24`, group `"skill_window"`): Pack 38-styled modal toggled by `skill_window` action.
- `assets/ui/hud38/`: minimal runtime subset from `Deliverables/astra/38-hud/stage/hud38/` (`panel.png`, `strap.png`, `well.png`, `lock.png`, `portrait.png`, `fists.png`, `roll.png`, `Bitter.ttf`, `OFL.txt` + `.import` sidecars). Reuses PR #83's `assets/ui/skills/*.png`.

### Files to Change (with Line References)
| File | Lines (`main` / `[PR83]`) | Change |
| --- | --- | --- |
| `scripts/core/controls.gd` | `KEYS` L9–26 (`[PR83]` L9–27) | Add `"skill_window": [KEY_K]` (physical key, rebindable). |
| `scripts/core/game.gd` | L46–52; L334–343 | Add `skill_unlock_overrides := {}`, `campaign_level := 1`, `quest2_done := false`, `is_skill_unlocked(id, role)`, `skill_unlock_text(id)`. In `mouse_look_wanted()`, return `false` **before** `camera_turn` when `skill_window` is visible so OTS never captures the cursor behind the modal. |
| `scripts/ui/hud.gd` | `_ready` L236–238 (`[PR83]` L245–247); `_process` L321 (`[PR83]` L335) | Add `skill_window.gd` via `add_sibling.call_deferred(...)`. Add `K skills` to bottom hint bar. |
| `scripts/ui/skill_bar.gd` | `[PR83]` `Slot.refresh` L180–196, `_draw` L197–224 | Read `locked := not Game.is_skill_unlocked(id, hero.role)`; locked slots render dimmed + `lock.png` padlock (matching K window). |
| `scripts/ui/controls_panel.gd` | `groups()` L51–58 (`[PR83]` L53–60) | Add `[Controls.key_label(&"skill_window"), "Skill window"]` (live rebind). |
| `scripts/actors/hero.gd` | `_try_counter` L817–826, `_try_spin` L1345–1350, `_try_leap` L927, `_try_bash` L1038, `skill_usable` (`[PR83]` L1214–1220) | Gate skill activation on `Game.is_skill_unlocked(id, role)` so locked skills cannot cast (always `true` in arena unless overridden). |

### Data Fields, Camera & Rebinding Integration
- **Schema per entry:** `{role, name, action, icon, hint, cd_key, cost_mp, unlock_kind (&"start"|&"quest"|&"level"), unlock_req, unlock_label, glyph_slots: 2}`.
- **Arena vs campaign unlocks:** `Game.is_skill_unlocked(id, role)` checks `skill_unlock_overrides` first (for autotests / F3 lock preview), returns `true` for the current class in `combat_arena` (preserving D81; Quickening stays `false` on Wanderer), and otherwise checks `quest2_done` / `campaign_level`.
- **ISO + OTS (`V`) cameras:** Opening `K` calls `Controls.release_all()` and `Game.register_mouse_blocker(&"skill_window", true)`. In **OTS**, `Game.mouse_look_wanted()` returns `false` → `Game._sync_mouse_mode()` (`game.gd:351`) sets `MOUSE_MODE_VISIBLE` and `hud.gd:307` hides `_reticle`. In **ISO**, `Hero._mouse_blocked()` (`hero.gd:710`) blocks clicks from swinging/guarding. Closing restores OTS capture automatically on the next frame.
- **Esc & lifecycle:** `SkillWindow._input()` intercepts `skill_window`, `pause` (`Esc`), and `ui_cancel` while visible and calls `set_input_as_handled()`, closing `K` before `Game._unhandled_input` (`game.gd:236`) can pause. Non-pausing (TERA-style); auto-closes if `hero.state == Hero.State.DEAD`.
- **Rebinding:** Row keycaps, Quickening footer keycap, and Close button call `Controls.key_label(action)` dynamically on open and on each redraw check, so runtime `InputMap` rebinds appear immediately.

### Autotest Cases & Risks (K Window)
- **Tests (`--class-check` + `--view-check`):** (1) `SkillCatalog` resolves every icon/action and renders 2 / 7 / 6 rows + Quickening footer for Wanderer / Guardian / Duelist; (2) `Game.skill_unlock_overrides[&"breakthrough"] = false` greys row + shows unlock text + blocks `E` cast + marks `SkillBar` slot locked; (3) rebinding `crescent` → `KEY_F` and `skill_window` → `KEY_J` updates keycaps and toggles window via `J`; (4) in ISO and OTS (`V`), opening `K` locks mouse, clears `mouse_look_wanted()`, hides reticle, blocks LMB clicks, and `Esc` closes `K` without pausing (`not Game.is_pause_shown()`).
- **Risks:** (a) *Esc/Pause race* — mitigated by handling `Esc` in `SkillWindow._input()` ahead of `Game._unhandled_input`; (b) *Missing exported PNGs/font* — mitigated by `preload()`ing every Pack 38 asset + committing `.import` files; (c) *PR #83 merge order* — merge PR #83 first so `SkillBar` and `Controls.key_label()` exist on `main`.

---

## 2. Quickening (`Shift`) — Size: **Medium** (1 PR after PR #83)

### Rules & Step-by-Step Timing / Attack-Speed Math
- **Specs (D122):** Rebindable `speed_burst` (`KEY_SHIFT`, already in `[PR83] controls.gd:19`), Guardian & Duelist only (blocked on Wanderer). Grants **`+30%` attack speed (`1.30×`) for `30.0 s`** with a **`60.0 s` cooldown counted from activation** (`30 s` active + `30 s` downtime = `50%` uptime). Unlocks at **Quest 2**. Both `quickening_time` and `quickening_cd` reset on **dungeon entry** and **shrine respawn**.
- **Off-GCD activation:** Triggers instantly in idle, move, block, attack, or skill states without cancelling the current state (blocked when `DEAD`, `GUARD_BREAK`, `role == Role.FISTS`, locked, or `quickening_cd > 0`). Latches onto the **next** swing or skill cast so no active hitbox shifts mid-swing.
- **Speed math:** `quickening_factor() = Game.tuning.quickening_speed_mult` (`1.30`) while `quickening_time > 0.0 and role != Role.FISTS`, else `1.0`. `effective_attack_speed() = attack_speed_mult * quickening_factor()`. Any scaled move of duration $T_0$ becomes:
  $$T_{\text{quick}} = \frac{T_0}{1.30} \approx 0.7692 \, T_0 \quad (-23.08\% \text{ duration}, \; +30.0\% \text{ cadence & DPS; identical hit count & damage/hit})$$

#### Step-by-Step Scaled Timings (`attack_speed_mult = 1.0`, `quickening = 1.30×`)
| Move (`hero.gd` source) | Base → Quick Rate | Base Time (`1.0×`) | Quickening (`1.30×`) | Notes |
| --- | --- | --- | --- | --- |
| **Guardian Thrust 1/2/3** (`CLASS_CLIPS` `[12/20/26]`, `[11/19/25]`, `[18/33/38]` f) | `0.85 → 1.105` | Contact `0.235/0.216/0.353 s`; chain `0.392/0.373`; end3 `0.745 s` | Contact `0.181/0.166/0.271 s`; chain `0.302/0.287`; end3 `0.573 s` | Scale `lunge_time` & `sword_pause` (`0.25 → 0.192 s`) by `1/1.3`. Full 3-hit loop: **`1.760 s → 1.354 s`** (`32.4 → 42.1` DPS vs 1 DEF). |
| **Duelist Blade Combo 1/2/3** (`[14/24/29]`, `[13/23/28]`, `[20/34/41]` f) | `1.00 → 1.300` | Contact `0.233/0.217/0.333 s`; chain `0.400/0.383`; end3 `0.683 s` | Contact `0.179/0.167/0.256 s`; chain `0.308/0.295`; end3 `0.526 s` | `sword_pause` `0.25 → 0.192 s`. Full 3-hit loop: **`1.717 s → 1.321 s`** (`24.5 → 31.8` DPS vs 1 DEF). |
| **Shieldquake (Q)** (F31 land / F53 end) | Slow `0.70 → 0.91`; Fast(F5) `1.00 → 1.30` | Slow `0.738 / 1.262 s`; Fast `0.433 / 0.800 s` | Slow `0.568 / 0.971 s`; Fast `0.333 / 0.615 s` | Multiply `_q_rate` by `effective_attack_speed()`. |
| **Breakthrough (E)** (F30 charge + F32 hits) | `0.85 → 1.105` | Full `1.216 s` (`62 / 51`) | Full `0.935 s` (`62 / 66.3`) | `_cast_rate = _rate(&"rush_rate") * effective_attack_speed()`. |
| **Guardian's Roar (R)** (F30 shout / F60 end) | `0.85 → 1.105` | Shout `0.588 s`; end `1.176 s` | Shout `0.452 s`; end `0.905 s` | `special_arcs.start_roar()` already takes `_cast_rate`. |
| **Shield Bash (Space)** (F7 / F19 / F35) | `0.60 → 0.780` | `0.194 / 0.528 / 0.972 s` | `0.150 / 0.406 / 0.748 s` | `_cast_rate` scales step speeds and both strikes together. |
| **Crystal Flurry (Q)** (F7 / F56 fan / F66 end; 4 f wind at `0.3×` = `13.33` ticks) | Slow `0.60 → 0.78`; Fast(F5) `1.00 → 1.30` | Slow `0.194 / 1.815 / 2.093 s`; Fast `0.033 / 1.006 / 1.172 s` | Slow `0.150 / 1.396 / 1.610 s`; Fast `0.026 / 0.774 / 0.902 s` | `flurry_frame()` and `special_arcs.start_flurry()` already scale on `_q_rate`. |
| **Passing Cut (E)** (F23 charge + F21 cuts) | `1.00 → 1.300` | Full `0.733 s` (`+0.083 / +0.217 s` cuts) | Full `0.564 s` (`+0.064 / +0.167 s` cuts) | Set `_cast_rate = effective_attack_speed()` for Duelist in `_start_skill()`. |
| **Blade Spiral (R)** (4 hits; F68 end) | `1.00 → 1.300` | 4th hit `0.886 s`; end `1.133 s` | 4th hit `0.682 s`; end `0.872 s` | Compare `st = state_time * _cast_rate` in `_tick_spin()` & pass `_cast_rate` to `special_arcs.release()`. |
| **Leaping Slash (Space)** (F24 air / F33 land / F54 end) | `0.75 → 0.975` | `0.533 / 0.733 / 1.200 s` (i-frames `0.85 s`) | `0.410 / 0.564 / 0.923 s` (i-frames `0.654 s`) | `airborne()` stays untouchable; post-land i-frames scale by `1/1.3` (`0.09 s` landing margin). |

- **Explicitly unchanged (`1.0×`):** Movement speed, Roll/Dash/Step Back duration & i-frames, Guard & guard refill, real-time hit-stop, all skill cooldowns, and chain/counter windows (`q_fast_entry_window = 0.8 s`, `combo_resume_window = 0.8 s`, `bash_window = 3.0 s` — never shrunk).

### Blue Hero Glow Visual & Skill Bar (`"SOON"` Slot) Hook-In
- **Hero blue glow (0 extra draw calls / 0 lights):** Add `instance uniform float quickening_glow : instance_index(3) = 0.0;` in `shaders/toon.gdshader` (`instance_index` 0–2 are `flash`, `dissolve`, `screen_door`):
  ```glsl
  if (quickening_glow > 0.0) {
      float q_rim = pow(side, 2.2) * 0.95 + 0.12;
      col = mix(col, col * vec3(0.86, 0.96, 1.15) + vec3(0.23, 0.55, 1.0) * q_rim, clamp(quickening_glow, 0.0, 1.0));
  }
  ```
  Applied before `flash` so white hit-flashes stay readable on top. Driven in `Hero._process()` at `0.78 + 0.22 * sin(t * 5.0)` while `quickening_time > 0.0` (fading out cleanly over `0.2 s` on expiry) via `CharacterVisual.set_quickening_glow(v)` across `_geoms`. Cerulean-cobalt `#3B8BFF` reads unmistakably blue on the hero while staying distinct from Frostleaf / Duelist ice (`#74E9FF`), Cult violet (`#9E42FF`), and Kintsugi gold (`#FFD65A`). Activation also emits `Fx.ring(global_position, 1.5, Color("3b8bff"), 0.42)` and `Sfx.play(&"weapon_awaken", global_position, -3.0, 0.04)` (temporary until `skill_quickening.ogg` is authored).
- **Skill bar (`"SOON"` → live slot) & cooldown hook-in (`[PR83] skill_bar.gd`):**
  1. Delete `built = id != &"quickening"` (`skill_bar.gd:181`) and the `"SOON"` label (`L215–217`); `ICONS[&"quickening"]` (`quickening.png`) is already preloaded at `L22`.
  2. Add `&"quickening": return quickening_cd` in `Hero.skill_cd_left()` (`[PR83] L1200–1209`) and `&"quickening": return can_use_quickening()` in `Hero.skill_usable()` (`[PR83] L1214–1220`).
  3. On `SkillBar.Slot`, add `active_frac: float = hero.quickening_frac()` for `&"quickening"`: while active (`0 < active_frac`), draw a **`#3B8BFF` 3 px active border** and a **4 px draining cerulean top bar** while the standard clockwise sweep shows the full `60 s` cooldown (`60 → 0`).
  4. In `hud.gd`, add a compact Pack 38-style **Quickening active buff pill** (`strap.png` + `quickening.png` + `"Quickening  24s"` + cerulean progress bar, hidden when `quickening_time <= 0`) docked below the HP/Guard bars (matching Pack 38 `guardian.png`/`duelist.png`, shifting `_shiori_frame` down cleanly only while shown).

### Files to Change (with Line References)
| File | Lines (`main` / `[PR83]`) | Change |
| --- | --- | --- |
| `scripts/core/combat_tuning.gd` & `config/tuning.tres` | `combat_tuning.gd:98–103`; `tuning.tres:25–27` | Export `quickening_speed_mult := 1.30`, `quickening_duration := 30.0`, `quickening_cooldown := 60.0`. |
| `scripts/actors/hero.gd` | L157–160; L408–425; L635–656; L850; L945; L1062; L1162; L1352–1421; L1469; L1613; L1781–1786; L2142; L2374; L2542–2559; `[PR83]` L1200–1220 | Add `quickening_time`, `quickening_cd`, `quickening_changed(active)`, `quickening_factor()`, `quickening_frac()`, `effective_attack_speed()`, `can_use_quickening()`, `try_quickening()`, `reset_quickening()`. Poll `speed_burst` off-GCD in `_poll_inputs()`. Apply `effective_attack_speed()` to `_clip_speed`, `_cast_rate`, `_q_rate`, lunge time, `_combo_rest`, and `_tick_spin`. Drive blue glow in `_process()`; reset in `switch_class()` and `_die()`. |
| `scripts/actors/special_arcs.gd` | `release` L133–143; `_track_spin` L230–249; `_over` L976 | Accept `rate := 1.0` in `release()`, store `_spin_rate`, scale spin `age` by `_spin_rate` so Blade Spiral wake finishes in sync at `1.30×`. |
| `scripts/actors/character_visual.gd` & `shaders/toon.gdshader` | `character_visual.gd:266–280`; `toon.gdshader:27–29, 67–75` | Add `set_quickening_glow(v: float)` caching last value and `instance uniform float quickening_glow : instance_index(3) = 0.0;`. |
| `scripts/core/game.gd` & `scripts/core/arena.gd` | `game.gd:218`; `arena.gd:143–149, 179–182` | Add `Game.on_dungeon_entered(hero)` and `Game.on_shrine_respawn(hero)` calling `hero.reset_quickening()`; call `hero.reset_quickening()` in `arena.set_boss_mode()`. |
| `scripts/ui/skill_bar.gd`, `hud.gd`, `controls_panel.gd`, `arena_stats_panel.gd` | `[PR83]` `skill_bar.gd:180–224`; `hud.gd:80–115`; `controls_panel.gd:36–51`; `arena_stats_panel.gd:242–248` | Activate Quickening tile (remove `"SOON"`), add Pack 38 active buff pill, update `H` Controls line, and show Quickening active/CD status in `F3` hero readout. |

### Autotest Cases & Risks (Quickening)
- **Tests (`tools/class_check.gd` or `tools/quickening_check.gd` wired into `run_autotest.ps1` + `game.gd:102`, plus `--view-check`):** (1) Wanderer cannot cast; Guardian/Duelist can cast when unlocked and fail when locked via `skill_unlock_overrides`; (2) `quickening_time == 30.0`, `quickening_cd == 60.0`, off-GCD mid-swing preserves `State.ATTACK`, at `30 s` active expires with `30 s` CD remaining; (3) Guardian Thrust & Duelist Blade Combo loops run `1/1.30 ± 2%` faster with unchanged damage; Q/E/R/Bash/Leap finish `~23%` faster with exact hit counts (Flurry `11`, Spiral `4`, Breakthrough `3`, Passing Cut `2`, Bash `2`, Leap `2`); (4) Move speed, Dash/Step Back, Guard refill, and other CDs remain `1.0×`; (5) `on_dungeon_entered`, `on_shrine_respawn`, `set_boss_mode`, and `switch_class` clear timers and glow (`0.0`); (6) `--view-check`: `"SOON"` gone, rebound keycap updates, active pill + blue rim visible while active, sweep visible on CD.
- **Risks:** (a) *Multi-frame jump at high F3 `attack_speed_mult × 1.30`* — Flurry/Spiral/Rush already use `while` loops; verify `_tick_bash` and `_tick_leap` advance both stages cleanly if a single tick crosses both; (b) *GL Compatibility instance uniform cap (16)* — slot `3` is safely within budget and adds 0 draw calls; (c) *Temporary SFX reuse* — pitch-shift `weapon_awaken` (`+0.18` / `-3 dB`) until dedicated `skill_quickening.ogg` lands.

---

## 3. Report: Choices Made, What Could Not Be Found, and Game Bible Conflicts

### Choices Made (and Why)
1. **Stack on PR #83 (`claude/skill-bar-prompts`):** Reuses PR #83's `SkillBar`, Pack 37 PNGs, `Controls.key_label()`, `speed_burst`, and `Hero.skill_cd_left()` rather than duplicating HUD work.
2. **Data-driven `SkillCatalog` + arena-unlocked default:** Preserves D81 open arena testing while enforcing Quest 2 unlocks in campaign and allowing a 1-table change if Lior later staggers unlocks by level (OQ #1).
3. **Hidden 140 px glyph bay:** Reserves horizontal room in every K-window row for Phase 4 glyphs without visual clutter today.
4. **Cerulean-cobalt `#3B8BFF` shader rim (`instance_index(3)`):** Fulfils the blue hero glow at 0 extra draw calls while staying distinct from Frostleaf / Duelist ice (`#74E9FF`), Cult violet (`#9E42FF`), and Kintsugi gold (`#FFD65A`).
5. **Off-GCD activation; scale basics & offensive skills, keep evades/CDs/reaction windows `1.0×`:** Feels snappy like TERA and avoids punishing players by shrinking their `0.8 s` Q-chain or `3.0 s` Bash windows.
6. **Top-left Pack 38 active pill + bottom SkillBar CD sweep:** Keeps the `30 s` active timer and `60 s` cooldown readable simultaneously without overlapping two countdown numbers on one `72 px` tile.

### What Could Not Be Found (Not Built on `main` Yet)
- **The `"SOON"` skill bar slot** is not in `C:\AI PROJECTS 2027\ChibiValley` (`main` is `718d64d`); it exists in unmerged PR #83 (`C:\AI PROJECTS 2027\Hakuyo-wt\skill-bar-prompts\scripts\ui\skill_bar.gd:181,215–217`).
- **Campaign level/quest tracker, dungeon entry flow, and shrine respawn system** do not exist in `scripts/` yet (only `arena.gd` and `Game.story_gear`); the plan defines `Game.is_skill_unlocked()`, `Game.on_dungeon_entered()`, and `Game.on_shrine_respawn()` so future campaign scenes plug straight in.
- **No `skill_quickening.ogg`** exists in `assets/sfx/` (`sfx.gd:9–19`).

### Conflicts with the Game Bible
- **Unlock timing (`03-classes-and-skills.md:12,112`, `13-open-questions.md:9` vs K window):** D120 and D122 unlock the full class kit + Quickening at Quest 2, leaving nothing locked after class choice, while Pack 38 mockups show illustrative Level 5 / Bell Warden locks. Resolved with `SkillCatalog` defaulting to Quest 2 + `skill_unlock_overrides` for testing/preview until OQ #1 is decided.
- **Quickening visual (`12-roadmap.md:37` & Draft 11 `speed-burst/NOTES.md:36` vs prompt):** `12-roadmap.md` puts a blue glow *on the blades* (warning about Frostleaf), Draft 11 used *white-gold* on the hero, and this task asks for a **blue glow on the hero**. Resolved with cerulean-cobalt `#3B8BFF` on the hero + held weapon (`_geoms`), distinct from both Frostleaf cyan and Kintsugi gold.
- **Pack 38 Quickening accent colour (`hud38/hud.gd:21,187,465`):** Pack 38 tints Quickening olive-sage (`#D2DCA5`); switching its active accent to cerulean `#7CC2FF` / `#3B8BFF` aligns the HUD with the hero's blue glow (`09-art-and-design-system.md:46`).
