# Hakuyō · Brief 06 · Rolls and class defence

## Aegis landing revision

[New motion study](roll-and-guard/aegis-rim.gif) · [Slow motion](roll-and-guard/aegis-slow.gif) · [Frame 31](roll-and-guard/impact.png)

The current roll-and-guard/moves_patch.cfg replaces the earlier descent in move_counter. The shield leads with its lower rim at 89 degrees to the floor. Its centre and face targets stay fixed from frame 31 to 37 while the hero compresses behind it. Recovery still ends at frame 53. The GIFs use a stylised drawn rig and an illustrative golden shockwave. The earlier aegis.gif is superseded. The old bake reported 0.48 mm clearance at frame 31. Recheck the new mesh clearance in Godot before accepting the landing.

## Current class ownership

Lior retired Warrior (Swordsman) cross block. Space roll is the only defensive action. No guard gauge, block, parry, riposte or RMB evade. E Rush is an attack. Spin Sweep moves to Swordsman R. Lancer keeps the shield, Aegis and backward step. Leave Lancer R empty.

| Class | Space | RMB | Q | E | R |
| --- | --- | --- | --- | --- | --- |
| Fists | Roll | — | — | — | — |
| Lancer | Backstep | Hold shield | Aegis Reversal after a block | Rush | — |
| Swordsman | Roll ×2 | — | Crosscut | Rush | Spin Sweep |

- [Spin Sweep GIF](roll-and-guard/twin-spin.gif) and [still](roll-and-guard/twin-spin.png) show the new dual sword pose study at reduced playback speed. The actual clip retains frame 11 release and frame 47 finish at 60 Hz.
- [Shared moves patch](roll-and-guard/moves_patch.cfg) contains three replacements and a new move_twin_spin section. Use this patch over the prior Brief 06 class source. The old root CFG, ZIP, diff, RES and previous test results are historical.
- [Cross block archive](roll-and-guard/archive/cross-block.zip) preserves the isolated section, GIF, former patch, review, plan and integration notes. The original cross.gif remains as an archival copy only.
- [Review](roll-and-guard/review.html), [plan](roll-and-guard-plan.md) and [Claude handoff](roll-and-guard/integration.md) reflect this revision. Keep the proposed guard-spark.svg only for Lancer testing. Recheck the visual glitch in Godot.
- No Spin Sweep work remains for the future pike. Revisit Lancer draw, stow, idle, guard, locomotion, three thrusts, backstep, independent Rush, Aegis, hurt and death with the actual pike. Weapon awakening remains deferred.
- Motion data and studies only. Live input, UI, gameplay, bake, collision checks and Godot tests await Claude. Previous build files are unchanged.

## Archive · Earlier playable revision

The following instructions and results describe the previous build only. Use the approved revision above for the next integration.

## Start with Rush

| Class | E attack | Space evade | RMB defence |
| --- | --- | --- | --- |
| Swordsman | [Rush into a cut](media/rush.gif) · 3 s | Flash · 2.25 s | One-hit cross block · 5 s |
| Lancer | [Rush into a shield hit](media/return.gif) · 5 s, after a block | Backstep only · 1.50 s | Shield and guard meter |

These are starting cooldowns for playtesting. Swordsman has the longer dodge cooldown and can initiate Rush directly. Lancer needs a successful block and has one evasive move. E grants no invulnerability. An enemy can interrupt it. The current Lancer still uses a sword as the pike stand-in.

## Play the revision

Open `C:\AI PROJECTS 2027\Hakuyo-preview\astra-06\run_game.bat`. The local Godot 4.8 arena starts on fists. The existing astra-06 copy has been updated from its previous Brief 06 state. The original astra-04 preview and ChibiValley game files remain unchanged.

Open [the movement gallery](review.html) for 21 clips with still frames. [Arena at launch](arena.png) shows normal play scale. The clips keep the game camera angle and zoom in for review. They use scripted inputs and staged incoming contacts, including a scripted block to show each reaction. A separate test uses a moving cultist with invincibility disabled.

| Test key | LMB | Space | RMB | Q | E |
| --- | --- | --- | --- | --- | --- |
| 1 · Fists | Right, left, rising right | Directional dash | — | — | — |
| 2 · Lancer | Jab, jab, lunge | Backstep | Hold shield guard | Spin Sweep | Shield impact after a block |
| 3 · Swordsman | Right, left, right, crossing finish | Flash | One-hit cross block | Crosscut | Rush and slash |

Use WASD or arrows to move, mouse to aim, H for controls and F3 for tuning. Close the T spawner before switching. The number keys reset action state, cooldowns, queued input and resource charge. They are only for the preview. Inventory changes are disabled in this mode.

## First five checks

1. Press **3**. Run away from the camera before engaging the cultist. Both swords sit in a shallow X on the back. Tap LMB and keep moving. The combat run pulls both hands behind the hips. Watch [the full change](media/draw.gif), [the side view](media/combat-side.gif) and [the rear idle](media/idle.gif).
2. Tap **Space** in a direction. Look for a brief silver-cyan trail and fading silhouettes. Tap **RMB** separately. The crossed swords can catch one frontal attack. A second hit goes through. The block uses a cooldown without a guard meter.
3. Aim through two enemies and press **E**. The Swordsman stops at the first one and slashes once. Try E again immediately, then try Space. Rush and Flash have independent cooldowns. Aim at open ground to check that a miss still spends the charge.
4. Press **2** and strafe while tapping **Space**. Lancer moves away from the cursor and keeps the shield facing it. Try E before a block, then hold RMB into an attack and press E when OPEN appears. At point-blank range the shield hits in place. Try a backstep first and then E within the 1.8 s window.
5. Press **1**. Tap Space with a direction, then while stationary. Fists dash along movement or toward aim. No forced retreat or parry.

## Design and tuning

- Swordsman uses two copies of the existing sword at 80% uniform scale. Separate spine attachments stagger the blades in depth. Travel idle and walk use the original relaxed arm motion. Running outside combat keeps both blades on the back. In combat, the running clip takes over above 72% speed and stays active down to 61% to avoid repeated switching. The stationary combat-ready pose remains drawn. Hand and back sockets swap immediately so attacks start on the original input frame. There is no extra reach-over-shoulder animation.
- **Flash** travels up to 1.56 m in 0.095 s. Recovery completes at frame 20. Movement input selects direction, with a lateral fallback. Evasion lasts 0.28 s and cooldown is 2.25 s. The first 0.18 s still reward a precisely timed evade with a 1.85× LMB riposte for 1.45 s. An unblockable strike cannot grant that bonus. A buffered riposte can follow the caught attacker through a side swap within 2.12 m and clear sight. A later click assists within 55° of aim. The return step is capped at 1.31 m and requires real blade contact.
- **Cross block** is independent of Flash. I chose a half-second active pose and a cooldown starting on the press, including a missed attempt. The default is one frontal, blockable hit every 5 s. Holding RMB never repeats it. F3 exposes Twin block CD and the separate Flash parry window. The normal Swordsman combo and Crosscut retain their original contact timings.
- **Rush** locks the cursor direction on activation and charges up to 3.6 m without auto-targeting. The first living enemy in the lane stops travel. Contact starts a follow-through at the enemy edge, with one damage check six frames later. The victim must still be in reach, in front and clear of cover. A miss, a wall, an interruption or a departed target still spends the cooldown. Rush has no dodge frames and cannot trigger Perfect Flash.
- **Swordsman E** uses a diagonal cut with a silver trail, 24 base damage, 0.046 s of hit-stop and a 3 s cooldown. No prior block is required. **Lancer E** spends a 1.8 s guard window for a heavier shield hit with 32 base damage, 0.072 s of hit-stop and a 5 s cooldown. Attack scaling, defence and critical hits affect displayed numbers. These values are my proposed starting balance.
- [F3](media/stats.png) exposes Backstep CD, Flash CD, Twin rush CD, Lancer rush CD, Rush range and Rush window. Cooldowns apply to the next activation. The HUD shows separate remaining times for E and Space.
- **Aegis Reversal** remains available only in the old comparison arena via `run_game.bat -- --legacy-04`. The class preview uses E for Rush and has no new R binding. The old targeted Flashstep is superseded.
- **Backstep** always travels opposite aim up to 1.42 m even with movement input. The hop keeps the shield forward. Evasion lasts 0.22 s and cooldown is 1.50 s. **Fist dash** covers up to 1.82 m with 0.22 s of evasion and a 0.72 s cooldown. Fists use physical feedback only.
- All normal attacks remain single-target. Combat input buffering, cover checks, gold Lancer effects and silver-cyan Swordsman feedback carry forward. The finisher pause defaults to 0.25 s.

## Timing

Frames are offsets on the 60 fps animation timeline. Basic strikes use swept contact, so exact contact can vary. The 30 fps review GIFs include a lead-in and pause for 0.35 s on their final frame.

| Action | Impact or action frames | Timing |
| --- | --- | --- |
| Fists | 15 / 8 / 14 | 0.250 / 0.133 / 0.233 s. Left jab plays at 0.95× |
| Lancer thrusts | 12 / 11 / 18 | 0.200 / 0.183 / 0.300 s |
| Spin Sweep | Release 11, end 47 | Full circle by 0.536 s. Active until 0.591 s |
| Twin cuts | 9 / 8 / 10 / 13 | 0.150 / 0.133 / 0.167 / 0.217 s |
| Riposte | 8 | Left blade at 0.133 s |
| Crosscut | 12 and 18 | Two frontal hits at 0.200 and 0.300 s, 4 s cooldown |
| Cross block | Full X near 5, expires 30 | Active from press for one contact, up to 0.50 s |
| Swordsman Rush | Travel about 4–15, miss ends 22 | Contact starts twin_impact, hit at frame 6 and end at 18 relative to contact |
| Lancer Rush | Travel about 4–20, miss ends 27 | Contact starts knight_impact, hit at frame 6 and end at 22 relative to contact |
| Flash / backstep / fist dash | End 20 / 29 / 22 | Movement only |

## TERA reference study

The animation work uses Hakuyō's rig, effects and original pose keys. The following references informed the movement categories. Exact timings, the back sockets and the class restrictions are Hakuyō choices.

- [Warrior guide](https://teraconsole.com/warrior/), [Warrior skills](https://tera.fandom.com/wiki/Warrior_skills) and [twin swords](https://tera.fandom.com/wiki/Twin_Swords) informed the paired silhouette and crossed defence. [Awakened Warrior video](https://www.youtube.com/watch?v=oCjdjFwkMII) and [Warrior gameplay](https://www.youtube.com/watch?v=aaNUKMP0YXo) are additional visual comparisons.
- [Charging Slash](https://tera.fandom.com/wiki/Charging_Slash) and [Lancer skills](https://tera.fandom.com/wiki/Lancer_skills) informed the difference between a quick rush and a heavier shield-led advance. [Lancer Snapshot](https://www.youtube.com/watch?v=LNMxBC6z_Ec) is a gameplay reference.
- [Movement skills](https://tera.fandom.com/wiki/Skill), [Teleport Jaunt](https://tera.fandom.com/wiki/Teleport_Jaunt_%28Sorcerer%29) and [Brawler skills](https://tera.fandom.com/wiki/Brawler_skills) helped separate the backstep, Flash and grounded unarmed dash. No reference animation or game asset was imported.

## Files and shared move review

[preview.diff](preview.diff) compares the text files with astra-04. [preview-source.zip](preview-source.zip) contains the 14 changed or added source and UID files with project-relative paths. It is a review bundle. Play the installed preview folder. [inventory.txt](inventory.txt) lists package files and hashes. The media/previous folder preserves the four superseded action examples for comparison.

**Merge the shared moves by section name.** The copy already includes them. Never append the patch twice or overwrite another branch's pike sections with this snapshot.

- `config/hero_moves.cfg` adds the 22 sections in [moves_patch.cfg](moves_patch.cfg) to the 04 base. Existing 04 sections, including the old counter, are preserved. For twin-only keys, `face` and `shield_across` encode the offhand blade and edge.
  - `[move_twin_ready]`
  - `[move_twin_cut1]`
  - `[move_twin_cut2]`
  - `[move_twin_cut3]`
  - `[move_twin_cut4]`
  - `[move_twin_cross]`
  - `[clip_twin_run]`
  - `[move_twin_rush]`
  - `[move_twin_impact]`
  - `[move_twin_dodge]`
  - `[move_twin_block]`
  - `[move_twin_riposte]`
  - `[move_bare_dash]`
  - `[move_knight_ready]`
  - `[clip_knight_run]`
  - `[move_knight_step]`
  - `[move_knight_rush]`
  - `[move_knight_impact]`
  - `[move_knight_jab1]`
  - `[move_knight_jab2]`
  - `[move_knight_jab3]`
  - `[move_knight_spin]`
- Compared with the first 06 draft, retire `move_twin_idle`, `clip_twin_walk`, `move_twin_flash` and `move_bare_step`. Replace matching revised sections by name and use the complete 22-section list above. Preserve unrelated sections.
- `tools/pose_baker.gd` reads the shared file and adds offhand orientation, arm interpolation and clearance handling. `assets/characters/hero/moves.res` is the full regenerated library. [moves.res](moves.res) is the tested snapshot. Re-bake after merging with a newer branch. `config/assets.cfg` was remeasured for its 16 registered entries and stayed identical to 04.
- `scripts/actors/hero.gd` registers class clips and timings, loadouts, gait changes, movement, targeting, attack buffering, class defence, cooldowns and resources.
- `scripts/actors/character_visual.gd` manages the twin grips, crossed back sockets, hand shape, blade points, gait filters and temporary Flash poses.
- `scripts/actors/special_arcs.gd` draws the cover-aware Crosscut with the existing gold effects.
- `scripts/core/fx.gd` resets interpolation when reusing pooled damage labels, slash trails and sparks in class mode. This keeps the first visible frame at the impact.
- `scripts/core/game.gd` selects preview or comparison mode and dispatches tests and filming.
- `scripts/ui/hud.gd`, `scripts/ui/controls_panel.gd` and `scripts/ui/arena_stats_panel.gd` update the class prompts, H and F3 respectively.
- `tools/class_check.gd` and `tools/class_film.gd`, each with a `.uid`, provide checks and review captures. Raw frames are in the copy under `build/astra06/`. No new imported model, scene, story path or launcher changes were needed.

## Pike follow-up

The current Lancer still holds the original sword in the right hand. Reconcile these actions against the dedicated pike branch before integration.

| Move | Second pass |
| --- | --- |
| Idle, equip, draw, stow | Final attachment, shaft length, carry angle and transition clearance |
| Ready, walk, turn, combat run, stop | Adopt the pike guard and run. Recheck wrist, elbow, shaft and gait blend |
| Jab 1, jab 2, lunge | Use the dedicated thrusts. Measure tip travel, reach, impact, chain, recovery and stopping distance individually |
| Shield raise, crouch, hold, recoil, release and break | Verify right arm, shaft and head clearance through each blend |
| Backstep | Check tip and butt through backward lift, landing and return to shield |
| Guard-triggered rush | Refit the forward arm, travel distance, shaft path, collision stop, shield impact and recovery against the real pike |
| Spin Sweep | Rebuild the right-arm arc, tip trail, radius, release timing, floor clearance and cover tests |
| Aegis Reversal if restored | Refit catch, jump, rim-first descent and recovery. Revalidate frame 31 against shield and pike clearance |
| Hurt, knockback, death and return | Check grip, prop visibility and blends |

## Verification and open items

- [Class suite](evidence/classes-console.log) and [repeat](evidence/exchange-console.log) each passed **143/143**. These include back and hand attachments, both blade directions through a combat stride, independent defence cooldowns, one-hit block, Rush interruption, first-contact damage, missed charge cooldowns, late cover, solid obstacles, actual cultist contact and a single enhanced return cut.
- [Brief 04 comparison](evidence/legacy-console.log) passed **97/97** in legacy mode. The older 337-check comparison log predates this movement revision and includes an intermittent shutdown leak. It is historical evidence only. The new class runs and normal launcher are the relevant preview checks.
- Reproduce with `run_game.bat --headless --fixed-fps 60 -- --classic --class-check`. For a fresh integration copy, import first, then run `--bake-moves --verify` and `--measure-hits` as game options before testing.
- Judge the delay between contact and the hit, especially when the shield starts at point-blank range. The cooldowns and damage are proposed playtest defaults. Full performance certification and story integration remain outside this preview.
- **Weapon awakening remains a future option.** The chosen echo stirs at the shrine, strengthens the inherited weapon in the first dungeon and fully awakens it after the first boss. No progression changes were made.
