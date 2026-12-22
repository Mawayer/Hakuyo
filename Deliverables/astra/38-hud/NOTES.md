# Hakuyō · Pack 38 · Dusk Coast HUD

[Open the gallery](gallery.html) · [Guardian](mockups/guardian.png) · [Duelist](mockups/duelist.png) · [Wanderer](mockups/wanderer.png) · [Bell Warden](mockups/boss.png) · [Skill window](mockups/skills_guardian.png) · [Rewards](mockups/chest.png)

This folder is a standalone proposal against [Mawayer/Hakuyo main at 718d64d](https://github.com/Mawayer/Hakuyo/tree/718d64d97bd2a878fbb8315d77a80077f960422b). The captures are Godot renders of the actual HUD scene on an original illustrated test stage. The live game and Pack 37 are unchanged. No models, game economy changes, git operations or external generation jobs were involved.

## Review locally

Open `gallery.html` directly. Choose a scene or use the arrow keys. The four resolution controls show the same Duelist state at the selected native resolution. “Open PNG” gives access to the original pixels.

On this PC, [Play.bat](Play.bat) starts a separate Godot 4.8 project with GL Compatibility. The copied `stage/tools/godot.ps1` calls the copied lock helper. It obtains an exclusive read handle on the existing shared lock and checks other Godot processes first. The helper never executes git or writes the shared file. It waits for the lock, including when the main game is running. The lock must already exist at `C:\AI PROJECTS 2027\Hakuyo-wt\.godot.lock` or at the path in `HAKUYO_GODOT_LOCK`. The preview redirects its project logs and editor cache to this pack. The outer `.gdignore` keeps the nested project out of the parent import.

| Preview input | Result |
|---|---|
| 1 / 2 / 3 | Reset the Wanderer, Guardian or Duelist test state |
| B / T | Show the boss encounter / open sample reward receipt |
| H / K / L | Preview help / skills for current state / skills with sample locks |
| LMB × 3 | Advance the example basic chain. The two advanced roles prompt Q on the third hit. |
| Guardian RMB / MMB | Simulate a successful block / Step Back |
| Duelist RMB | Spend a roll. The second pip refills on a shared recharge clock. |
| Space | Wanderer Roll, Guardian Shield Bash or Duelist Leaping Slash |
| Q / E / R | Simulate the assigned skill. E opens the next Q prompt in this preview. |
| F / P | Trigger the prompt / hold or resume the timers |
| U / M / G / J | Start 30 s Quickening / empty MP / toggle broken guard / remove 10 HP |
| Esc / Enter | Close a panel. Esc outside a panel exits the preview. |

The interactive harness is a UI test, with stationary actors, synthetic input outcomes and sample resource values. It has no combat simulation, collision, save, inventory or economy. For the on-cooldown to ready transition, press 3. Crystal Flurry has 0.6 s remaining inside the chain window. The second charge should refill without darkening a usable Dash. The sample K pages with locks are also available directly in the gallery.

## Package boundary

- **Runtime candidate** is [stage/hud38/](stage/hud38/). It contains the Godot scene, theme, Control, optional read-only bridge, textures, one font, license and import metadata. The resource paths assume this directory is copied to `res://hud38/`. Copy the folder with its sidecars. The two PNG sheets can later share the game's Pack 37 resource path if the UV order matches.
- **Harness only** includes `stage/project.godot`, `stage/preview/`, `stage/tools/`, `Preview.ps1` and `Play.bat`. Exclude generated `stage/.godot/` and `qa/` caches from any handoff into the game. The checks use a small Node fixture, without dependencies on game autoloads.
- **Art sources** are 21 editable SVGs in [source/](source/). The 15 HUD assets correspond to `stage/hud38/art/*.png`. Six `demo_*` images are in `stage/preview/`. No world art is needed by the live HUD. The PNGs were rasterized with Sharp. The scene uses a copy of the original 7 × 2 Pack 37 atlas plus a grayscale derivative, `skills/spent.png`. A slot samples a 256 px cell. The two Wanderer actions use new artwork.
- **Review material** includes [gallery.html](gallery.html), this document, and [mockups/](mockups/) with eight 1920 × 1080 compositions plus Duelist variants at 1280 × 720, 2560 × 1440 and 3840 × 2160.

## Integration map

The reference was the current text HUD, controls panel, input map, README, hero, combat effects and boss scripts on the pinned main revision. A separate [skill-bar and prompt change, PR 83](https://github.com/Mawayer/Hakuyo/pull/83), was reported in team notes. Reconcile its public getters, key rebinding, prompt settings and placement with this proposal if present at integration. Keep one belt and one prompt renderer.

| Piece | Pack 38 implementation | Hook in the game |
|---|---|---|
| Canvas and theme | `hud38/hud.tscn`, `coast.tres`, `hud.gd` | Instantiate once under the full-rect root of the CanvasLayer in `scripts/ui/hud.gd`. Preserve the current death panel, reticle, Shiori bark fallback, awakening notice, H screen, F3 and debug panels above the combat layer. |
| Hero header | `_vitals`, `portrait.png`, `panel.png`, `well.png` | Replaces the portrait, role name, health and guard bars. `hero.hp/max_hp`, `reserve.mp` and `Hero.MP_MAX` (30 on this revision). HP holds a short damage trail. Guard appears only with a shield, uses `guard_meter/guard_max` and marks `Game.tuning.guard_reblock_frac` when broken. |
| Level and EXP | `_vitals`, `_belt` | Pass `level`, `xp`, `xp_max` for the current level. The bars hide if data is absent. The sample progression is illustrative. |
| Actions | `_belt`, `_slot`, `_sweep`, `strap.png`, `skills/{atlas,spent}.png`, `fists.png`, `roll.png` | Replace old skill text, dash pip and charge pips. The bridge reads actual timers, cost, roll count, period and wait. Cooldown uses a clockwise mask plus tenths rounded up. A ready but unaffordable Blade Spiral shows Low MP. A counter outside its window says Block. |
| Follow-up | `set_snapshot`, `_belt` | Map combo end and rush follow-through to the same `hero.combo_q_ready()` window. The pinned version has only `_q_window` for seconds remaining. The bridge reads that field and divides by `tuning.q_fast_entry_window`. Prefer a public fraction getter if available. A successful Guardian block uses `bash_window_frac()` even during cooldown. Bash takes priority. Cooldown does not suppress the prompt. The icon becomes ready only while its window is still open. |
| Quickening, burn, companion | `_vitals`, cell 13 | Pass `quick` in seconds left from a real buff owner. UI clamps the bar to 30 s. `hero.has_burn()/burn_time` and the Shiori group supply burn, emergency readiness and cast progress. Keep the original off-screen dialogue path. Avoid duplicating the companion frame. |
| Boss | `_world`, `bell.png`, `gem.png` | From the boss group in `scripts/actors/boss_bell_warden.gd`, use `boss_display_name()`, HP fraction and `phase2_hp_frac()`. The preview marker sits at 45% from the left. Live phase labels stay boss-owned. |
| Enemy health | `bridge.gd:update`, `_world` | Use the enemy group. The bridge skips the boss, dead or hidden enemies and behind-camera targets. It projects the world anchor into HUD space, keeps a short health trail, and avoids intersecting labels. Optional `hud_height` metadata overrides the default 1.45 m. `kind_label` supplies the name. Check camera-specific heights in both views. |
| Damage and combo | `_world`, `combo`, optional `hits` | Preserve `scripts/core/fx.gd:number` and its pooled Label3D motion. Use Bitter and the white / gold palette for player hits if adopted. Keep the existing incoming damage and healing colors. The bridge sends no duplicate 2D hits. In the preview each hit supplies `at`, `amount`, `crit`. Combo count comes from `hero.combo_count`. |
| Skill book | `_book`, `lock.png`, K | Reads the current role, binding labels, base cooldowns and `locks`, a dictionary of numeric skill ID to unlock text. The progression owner must also enforce locks. K, Esc, Enter or the close button dismiss it. Quickening is listed separately. |
| Boss chest | `show_rewards`, `_chest`, `chest.png`, `coin.png`, `ore.png`, `bell.png`, `frostleaf.png` | Feed a settled drop list after the encounter. Pass every eligible row, including misses. Each row has `item`, `icon`, formatted `odds`, `won`, optional `result`. Five per page with arrows and buttons. The display never grants loot. `chest_closed` signals dismissal. |
| Minimap | `_world`, `compass.png` | Supply `map` with `name`, optional masked `texture`, heading in radians as `angle`, and player-relative `dots` in a unit circle. The default frame is north-up. `shore.png` is a schematic for the preview only. Without a map provider this corner remains clear. |
| Input ownership | `panel_changed(open)`, `close_panel()` | Register the HUD modal in the host panel/cursor checks in `scripts/core/game.gd`. Release held actions and prevent attacks, camera capture and pause from consuming panel input. Route Esc to the open panel before the host pause handler. Keep H on `scripts/ui/controls_panel.gd` in the game. The preview's H page is gated by `demo`. |

### Suggested insertion in the existing HUD

```gdscript
# Members of the existing CanvasLayer
var coast = preload("res://hud38/hud.tscn").instantiate()
var coast_data = preload("res://hud38/bridge.gd").new()

# In _ready after creating the full-rect HUD root
root.add_child(coast)

# In _process after binding the Hero, before early returns for missing targets
coast_data.update(coast, hero, Game.tuning, {"mp_max": Hero.MP_MAX})
```

The fourth argument is a dictionary of owner-supplied fields. Include level, EXP, buff seconds, locks and map only when available. Pass `hidden = true` when a host overlay must suppress the HUD. Refresh bindings through `coast_data.refresh_bindings()` after a rebind. `set_snapshot()` also accepts complete dictionaries directly. Route the existing controls rather than ticking both legacy and replacement widgets. Include the dynamically loaded PNGs in export presets that restrict resources to dependencies.

### Skill IDs and controls

IDs 0–13 follow the Pack 37 atlas in row-major order. The final two are local to the preview HUD.

| Role | LMB | RMB | Wheel click | Space | Q | E | R |
|---|---|---|---|---|---|---|---|
| Wanderer | 14 Fist Combo | — | — | 15 Roll | — | — | — |
| Guardian | 0 Thrust | 1 Guard | 2 Step Back | 3 Shield Bash | 4 Shieldquake | 5 Breakthrough | 6 Guardian’s Roar |
| Duelist | 7 Blade Combo | 8 Dash | — | 9 Leaping Slash | 10 Crystal Flurry | 11 Passing Cut | 12 Blade Spiral |

`scripts/core/controls.gd` registers attack, block, step_back, roll, dash, class_skill, crescent, counter and skill_r. The Q input is `crescent`, E is `counter` and R is `skill_r`. Cooldown fields on the hero are `counter_cd` or `crescent_cd` for Q, `rush_cd` for E, `r_cd` for R and `bash_cd` or `leap_cd` for the class action. Each cooldown tuple is remaining seconds followed by duration. The R sweep estimates the shortened base from its first observation. Supply the actual cast duration if attaching mid-cooldown. The numeric countdown uses the observed remaining time.

## Visual system and scaling

A 1920 × 1080 logical canvas uses the project's `canvas_items` and `keep` settings. Centered belt and upper corners stay in the safe rectangle. Other aspect ratios receive letterboxing. Slot art is 80 units, about 53 / 80 / 107 / 160 physical pixels at the four heights. The 256 px originals cover the largest target. Text uses the real font at render time. `_box` draws StyleBoxTexture nine-slices from 256 px sources. Texture margins are 60 px for the leather strap and panel and 34 px for the meter well. The helper scales the corners independently of the fill width. The gold boss marker has a percentage label, cooldown has a number, and lock and low-mana states use symbols or text as well as color.

Bitter is the only type family. This pack ships the unmodified [Bitter variable TTF from Google Fonts](https://github.com/google/fonts/tree/main/ofl/bitter), version 3.021, Copyright 2011 The Bitter Project Authors. [SIL Open Font License 1.1](stage/hud38/font/OFL.txt) is included. Retain it with redistributions. Runtime weights are 600 and 790. The gallery loads the same local typeface.

## Verification and limits

- Local Godot 4.8 stable imported the separate project. The bridge parsed and the headless behavior suite passed. It exercised the eight presets, block priority, cooldown transitions, charge spending and recovery, mana denial and spending, Quickening expiry, chest pagination, modal dismissal, real K/H input events and the bridge against a fixture.
- GL Compatibility rendered 11 distinct PNGs at native backing sizes via SubViewport. The scene was visually reviewed at combat and panel sizes. Native 720p and a native 4K crop were inspected. All PNGs decoded, sheet bytes matched Pack 37, SVG IDs were checked and both font files matched the upstream blob IDs.
- Local Chrome loaded every gallery entry, switched resolution, entered fullscreen and responded to keyboard navigation. Layout checks covered widths 320 through 1920. No external fetches are required for the gallery.
- The main game was not launched or edited. Integration with actual cameras, control suppression, rebinding, resource export, frame performance, localization and progression services still needs a game-side test. The project-specific `game-dev` capture tool was unavailable. These are direct Godot renders and tests.
- Unlock requirements, sample level and XP, sample loot quantities and rates (including 8% Frostleaf), schematic map and Quickening trigger are illustrative and await design approval. No open questions are required to inspect the pack.

### Reproduce in PowerShell from this directory

```powershell
powershell.exe -NoProfile -File .\Preview.ps1 -Mode import
powershell.exe -NoProfile -File .\Preview.ps1 -Mode check
powershell.exe -NoProfile -File .\Preview.ps1 -Mode capture
```

Capture replaces this pack's eleven mockup files. The local launcher starts the interactive demo when no mode is specified.
