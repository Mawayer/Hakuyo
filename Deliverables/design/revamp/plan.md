# Hakuyō revamp plan

Claude, 23 Dec 2026. Judged at `main` e618cc9. **Lior approved it the same day**, with all eight questions answered as recommended (D191 to D198 in `docs/DECISIONS.md`). What each PR found on the way is in its own text and in the game bible; this page stays as approved.
Evidence: [data/](data/) (measurements), pictures (69 MB, kept on Lior's PC only) and the scripts behind them (`tools/perf/feel_probe.gd`, `view_probe.gd`, `sheet.py`). "Iso" is the 2.5D camera, "TERA" the over-the-shoulder one. Frame rates are from Lior's PC (Intel UHD, 1080p). Remarks about other games are from general knowledge. An independent critique changed this plan; see [critique.md](critique.md).

## 1. Verdict

The foundation is good: a warm world, quick controls and a real story. What the player looks at most is behind it: the hits, the hero's face and the enemies. I would not start over. I would rebuild the head, replace the hit effects, correct the damage numbers, and hold new systems until those are done.

| # | Biggest problems | Evidence |
|---|---|---|
| 1 | **The numbers work against the design.** The Guardian's Q is weaker than his basic attacks, and base damage never grows while enemy health doubles. | One target: fast Shieldquake 33.6 damage per second, Thrust Combo 37.0. A level 1 cultist takes 3 or 4 hits, a level 4 one takes 6 or 8. |
| 2 | **Hits don't look like hits.** | The camera moves 0 to 8 pixels. Sparks are plain squares. Crystal Flurry's final fan is small and gone in about 0.2 s. The ten effects Lior approved (pack 20) are not in the game. |
| 3 | **The hero's face.** The head is weak, and the lighting makes it worse. | In shade, his skin goes from orange (hue 26°) to magenta (322°). In iso the side facing the camera is usually the shaded one. |
| 4 | **Enemies are hard to read.** | Cultist, caster and summoner share one dark hood. Caster shots hit instantly, so you can't walk out of them. In TERA the hero covers 63% of an enemy 1.5 m away. |
| 5 | **The game stutters.** | The slowest 1% of frames run at 30 to 56 FPS in iso, depending on the test. The goal is 60. |

| # | Biggest wins: protect these | Evidence |
|---|---|---|
| 1 | **Dusk Coast's look** | Houses, stalls, banners, sky and townsfolk belong together. |
| 2 | **Controls** | Basic attacks land in 0.17 to 0.21 s. After a combo, Flurry lands in 0.03 s and Shieldquake in 0.43 s. |
| 3 | **Warning shapes and the Warden's timing** | Wind-ups of 0.9 to 1.3 s with clear shapes and colours. |
| 4 | **The story** | The kneeling Warden and "Boat's in" is the best moment in the game. |
| 5 | **Tests, film tools and spare capacity** | 2,138 checks. Averages of 114 to 125 FPS across the region. |

## 2. Area A: combat feel

**Works:** controls, no stagger in skills, warning shapes, freeze frames (56 to 111 ms on most heavy hits).
**Doesn't:** Q's strength, visible impact, telling enemies apart, seeing past the hero in TERA.

### A1. Make the numbers match the design

- **Target:** a fast Shieldquake deals twice the combo's damage per second and a fast Flurry 1.7 times. An equal-level cultist takes at most 6 hits. In Genshin the big skill is the peak of the fight; here it isn't.
- **Change:** Shieldquake lands **60** (raw 61; 27 now). Flurry lands **74** (raw 5 per cut, raw 28 fan; 50 now). Flurry gets less because a finished combo halves its cooldown, so it comes about twice as often as it would.
- **Growth** uses numbers Lior already approved but the game never reads: the weapon range per level in `levels.json` and the weapon ladder in D142. The Warden fight keeps D117's +15% awakening.
- **Warden:** 1,800 → **2,900** health, or his fight gets about 40% shorter. **Changes Lior's rule D128** (keep his numbers as shipped).
- **Left as is:** Breakthrough, Shield Bash, Roar and Leaping Slash also deal less than the combo. They give movement, stun or taunt instead.
- **Verify:** `feel_probe.gd` shows 2.0 and 1.7, ± 0.1. New core checks hold the section 7 table.
- **Limit:** I measured one target. Shieldquake already gains in a crowd because it hits everyone around him.

### A2. Three strengths of hit

Monster Hunter makes light and heavy blows feel different through freeze, camera and effect together. Here nearly everything gets the same spark.

| Strength | Hits | Freeze | Camera push | Effect |
|---|---|---|---|---|
| Light | Combo 1 and 2, Spiral, first Passing Cut, first two of Breakthrough | 33 to 60 ms (combos keep today's) | 3 to 4 px | Small textured spark |
| Heavy | Last combo hit, second Passing Cut, last of Breakthrough, Shield Bash, Roar, Leaping Slash | 67 to 100 ms | 8 to 10 px, 3.5% zoom | Large spark, dust |
| Explosive | Shieldquake, Flurry's fan | 110 to 120 ms, 67 ms on a kill | 16 to 20 px, 5% zoom | Pack 20 effect, ground mark for 1.5 s, short flash of light |

- The push follows the blow and is the same size in both cameras (TERA gets 38% today).
- A killing blow has no freeze today. The stronger Shieldquake kills a cultist outright at levels 1 and 2, so Q needs one.
- Flurry's ten quick cuts keep zero freeze, as pack 35 advises.
- The white flash that hides the pose becomes a bright edge of at most 60 ms.
- The pause card gains a small settings page with a camera shake slider. No settings screen exists yet.
- **Verify:** the probe reports freeze and pixels inside these ranges in both cameras. In a silent film, a viewer can pick out each hit frame.

### A3. Enemies you can tell apart

Hades and Zelda enemies are recognisable from their outline alone.

- **Target:** someone new names cultist, caster and summoner correctly in 9 of 10 black silhouettes, in both cameras.
- **Change:** a tall split hood for the caster and a bell-frame headdress for the summoner, built into each model inside its 8,000 triangles, so no extra draw. Each kind gets its own wind-up sound. Caster shots become visible bolts at 9 m/s, which gives 0.64 s to react at 5.8 m. Violet stays the cult's warning colour.
- **Verify:** the silhouette test, plus an automated check that a hero walking sideways at 5.8 m is missed and one standing still is hit.

### A4. A TERA camera for fighting

TERA keeps the hero low and to one side so the target stays visible.

- **Target:** the hero covers at most 50% of an enemy at 1.5 m and 20% at 3 m, without touching the player's aim.
- **Change:** in combat stance the camera eases to 5.8 m back, pivot 1.6 m, shoulder 0.8 m. The mouse keeps full control of the angle. An enemy winding up behind the hero shows its outline through him. Add sideways and backward walking clips; he only has forward ones.

| Hero covers the enemy at | 0.9 m | 1.5 m | 3 m |
|---|---|---|---|
| Today | 75% | 63% | 35% |
| Proposed, same angle | 66% | 50% | 16% |
| Proposed, if the player looks 10° further down | 58% | 38% | 0% |

These compare bounding boxes, so true coverage is lower. Close up, the camera alone isn't enough, which is why the outline is needed.

- **Verify:** `view_probe.gd`, and foot sliding under 0.5 m/s in eight directions from `visual_film.gd`.

### A5. A bigger Warden fight

In Hades a boss owns the screen. Here he is a small figure on a large floor.

- **Target:** in iso the Warden fills at least 24% of the screen height (about 15% now) and the hero 12% (about 8% now).
- **Change:** the iso camera frames the two fighters instead of the whole floor. Claw, reap and lunge get three sounds instead of one. The room comes in PR 13.
- **Verify:** captures at 3, 6 and 9 m apart, with every warning shape fully on screen.

## 3. Area B: look and feel

**Works:** townsfolk, Shiori's design (no change), HUD style, colour language.
**Doesn't:** the hero's head, shaded skin, gear outlines, doubled HUD hints, the dark cave's flat light.

### B1. Warm shade (quick win)

- **Target:** shaded skin stays between hue 5° and 40°. The Wind Waker shades skin warm for the same reason.
- **Change:** take only the shader idea from the second face attempt (20014c0). By its shader values, skin lands at hue 12°. It needs skin and hair marked in the model's second UV set.
- **Verify:** stills in both cameras at four facings, on Dusk Coast and in the cave.

### B2. A new head, not a new hero

- **Judgement:** main's face is weak. The second attempt is clearly better, but its hair is still a flat bowl and its outline doesn't match the body. Two scripted heads have now missed the drawing Lior chose. The Meshy test model in pack 45 comes much closer, and it is paid for. Link's Awakening is the reference: large simple eyes that read from above.
- **Change:** fit that model's head and hair to the current body and 24-bone skeleton. All 44 clips and all gear stay. If the styles clash, use the whole pack 45 model and move the weights over.
- **Target:** Lior says yes to six stills (front, three-quarter and side, in both cameras) **before** any game work. At most 12,000 triangles, one 1024² texture.
- **Verify:** stills beside the pack 45 drawing, then every clip filmed with no tearing at the neck. The HUD portrait is redrawn from the new face.

### B3. Gear with a real shape: **changes Lior's rule D150**

In Monster Hunter you recognise armor by its outline. Here a robe and plate armor share one outline, gloves show nothing, and the Guardian's tier 1 helmet is a plain dome.

| Option | For | Against |
|---|---|---|
| Paint only (today) | Cheapest, no clipping | Gear never changes his outline |
| **Paint plus fitted pieces (recommended)** | Real shapes where they show: helmet, chest and skirt, gloves, boots | Needs hidden body parts and a clipping check |
| Fitted pieces only | Most freedom | Remakes finished gear, most clipping |

- **Change:** pieces share the one skeleton and merge into one mesh when equipped. Paint stays for tight cloth and recolours. Cosmetics stay on top and always visible, and rarity leaves keep working.
- **Order:** one helmet and one chest first, then stop for Lior's yes.
- **Verify:** clipping check on every clip, full gear under 150 draws, frame rate within 5%, no equip hitch over 16 ms (32 to 159 ms today).
- **Note:** the research doc says fitting "works today in `armor_kit.gd`". That script is only in a preview pack, so fitting has to be built.

### B4. HUD, conversations and cave light

- Show the combo hint once, not twice. Move Shiori's lines off the fighters. Hide arena test keys in normal play. Show an enemy's health bar only once it is hurt or fighting.
- In TERA, talking to Haru shows the hero's back while Haru is off screen. Use one framed shot for every conversation, as Genshin does.
- The cave's torches glow but light nothing. Paint pools of light on the floor (PR 13).
- **Verify:** no text over a character in the ten HUD captures. Each speaker's face visible in every conversation.

## 4. Area C: world, assets and systems

**Works:** Region 1's layout, its 13 quests, the shop and the opening.
**Doesn't:** the dungeon is one bare platform, long stretches of sand are empty, there is no map or music, and frames drop.

| | Target | Change | Verify |
|---|---|---|---|
| **C1 Stutter** | Slowest 1% at 60 FPS or more in both cameras on Low | Profile first: **the cause is unknown**. It also happens where no enemy is awake (42 to 59). The first pass is always worst, but later ones still drop to 38 to 46. First suspect: 120 physics steps a second bunching up | A real walked route (today's tools teleport), camera order swapped, three runs |
| **C2 Tide Cave** | All 7 rooms playable in 15 to 20 minutes (my estimate). TERA's dungeons are the model: packs, a mid-point, then the boss | Rooms 1 to 6 and the real Sea-Gate from packs 15, 19 and 29. This is also what Quest 5 lacks | Full run with both classes, under 150 draws per room |
| **C3 Coast** | Something to see or do every 20 m of the 403 m road (about 20 spots). Breath of the Wild always has a next thing in view | Dress empty sand with existing props. Fade roofs and trees that hide the hero in iso. Thin the TERA fog | A script lists the spots and fails on any gap over 20 m. Hero never hidden over 0.5 s |
| **C4 Finding your way** | No quest goal takes over 3 minutes longer than walking there | The north-up minimap and full map on `M`, already decided (D121, D164) | One timed playtest by Neon, one by Lior |
| **C5 Music** | No silent area | The 8 MVP tracks in MUSIC_PLAN v2 | Loops have no audible seam |

**Hold:** gathering, crafting, Kintsugi and rarity rolls wait until phases 1 and 2 are merged.

## 5. PR list

S is under 200 changed lines, M 200 to 600, L more or new models. Every PR also needs green autotests, a review by another session, its bible chapter and `build.py`. **Phases 0 and 1 go one after another**, because they share `hero.gd`, `camera_rig.gd`, `fx.gd` and `monster.gd`. Only PR 8 can run beside them.

| PR | Scope | Main files | Size | Risk | Accepted when | Bible |
|---|---|---|---|---|---|---|
| **Phase 0: measure** | | | | | | |
| 1 | Probes into `tools/`, a walked route, the stutter, all enemy shadows in one draw | `tools/perf/`, `monster.gd`, `camps.gd` | M | **High**: cause unknown | C1, 143 draws or fewer | 09 |
| **Phase 1: combat** | | | | | | |
| 2 | Q, growth, Warden health | `hero.gd`, `levels.json`, `tide_cave.cfg`, `gate_check.gd`, `shiori_check.gd`, `core_check.gd` | S | Low | A1 | 03 to 06 |
| 3 | Three strengths, push, flash, settings page | new `impact.gd`, `fx.gd`, `camera_rig.gd`, `hero.gd` | M | Medium: taste | A2 | 04, 08 |
| 4 | Pack 20 effects, sparks, ground marks | `special_arcs.gd`, `fx.gd`, `hero.gd` | L | Medium: draws | A2, at most 4 draws a skill | 03, 09 |
| 5 | Enemy shapes, sounds, bolts | `monster.gd`, `assets.cfg`, two models | M | Low | A3 | 04, 11 |
| 6 | TERA combat view, eight-way walking | `camera_rig.gd`, `hero.gd`, `moves.res` | M | Medium: comfort | A4 | 08, 10 |
| 7 | Warden framing and sounds | `camera_rig.gd`, `boss_bell_warden.gd` | S | Low | A5 | 06, 11 |
| **Phase 2: look** | | | | | | |
| 8 | Warm shade (may go first) | `toon.gdshader`, hero model | S | Low | B1 | 09 |
| 9 | New head, after the stills; carries over PR 8's marking | hero model, `tools/hero_rebuild/` | L | **High**: third attempt | B2 | 09 |
| 10 | HUD and conversation camera | `hud.gd`, `story_world.gd` | S | Low | B4 | 08 |
| 11 | Gear pilot: one helmet, one chest | `gear_look.gd`, hero model, new fitting tool | M | **High**: clipping | B3 | 05, 09 |
| 12 | All tiers on fitted pieces | gear assets | L | Medium | B3 | 05, 09 |
| **Phase 3: world** | | | | | | |
| 13 | Sea-Gate room, light, rooms 1 to 3 | new cave scene, `sea_gate.gd` | L | Medium | C2 | 02, 06 |
| 14 | Rooms 4 to 6, whole run | cave scene, `quests.json` | L | Medium | C2 | 02, 06 |
| 15 | Coast dressing, see-through roofs, fog | `dusk_coast.gd`, coast scene | M | Low | C3 | 02 |
| 16 | Map and minimap | new UI | M | Low | C4 | 08 |
| 17 | Music | audio | M | Low | C5 | 11 |

## 6. Asset needs

The Meshy balance was 38 credits when last recorded. Nothing here spends any until Lior says yes.

| Asset | Tool | Budget | Meshy credits |
|---|---|---|---|
| Hero head from pack 45 | Opus art pass in Blender | Whole hero 12,000 triangles, 1024², 1 material | 0 |
| Caster and summoner heads | Astra | Inside each model's 8,000 triangles and 1024² | 0 (fallback 2 × 15 = 30) |
| Effects, sparks, ground marks | Pack 20, Opus | 4 draws and 4,000 triangles a skill | 0 |
| Sideways and backward clips, 3 per class | Astra | 24 bones, no new mesh | 0 |
| Pilot helmet and chest | Astra model, Opus fitting | 1,200 triangles and 512² each | 0 (fallback 30) |
| Remaining gear pieces | Astra, or Meshy Smart Topology | 1,200 each; 4 worn = 4,800, over today's cap (decision 5) | 15 each, priced after the pilot |
| Tide Cave | Packs 15, 19, 29 | 150 draws and 150,000 triangles in view | 0 |
| Six sounds (Warden, wind-ups) | Existing sound script | n/a | 0 |
| Music | Lior, Stable Audio free plan | 8 tracks from about 12 takes | 0 |
| Critique, silhouette test, timed playtest | Neon (Gemini) | n/a | 0 |

## 7. Calculations

**Q on one target** (1 defence, no random crits)
- Guardian: combo 57 ÷ 1.540 s = 37.0 per second. Fast Shieldquake 27 ÷ 0.803 = 33.6. Used every 5 s: (27 + 37.0 × 4.197) ÷ 5 = 36.5, so Q **loses 1.5%**.
- Proposed: 2 × 37.0 × 0.803 = 59.4, rounded to **60**. Every 5 s: (60 + 155.3) ÷ 5 = 43.1, **+16%**.
- Duelist: combo 42 ÷ 1.129 = 37.2. Fast Flurry 50 ÷ 1.178 = 42.4.
- Proposed: cuts 10 × (5 − 1) = 40, fan 28 × 1.25 − 1 = 34, total **74**. 74 ÷ 1.178 = 62.8, which is **1.7×** the combo.
- With the halved cooldown, a simulated combo and Q rotation goes from 39.0 to **46.0 per second, +18%**. The lead over the Guardian stays about 7%, as today. At 88 damage it would have been 16%.

**Growth** = (average weapon range at the level + weapon bonus) ÷ (5 + 1.5), with 1.5 for a tier 1 weapon.

| Level | Cultist health | Growth | Guardian hits, now → new | Duelist hits, now → new | One Shieldquake |
|---|---|---|---|---|---|
| 1 | 48 | 6.5 ÷ 6.5 = 1.00 | 3 → 3 | 4 → 4 | 60, kills |
| 2 | 62 | 7.5 ÷ 6.5 = 1.15 | 4 → 3 | 5 → 5 | 69, kills |
| 3 | 78 | 8.0 ÷ 6.5 = 1.23 | 5 → 4 | 6 → 6 | 74 |
| 4 | 95 | 9.0 ÷ 6.5 = 1.38 | 6 → 4 | 8 → 6 | 83 |

Corrected in PR 2: the Duelist's hits at levels 2 and 3 read 4 and 5 here. He falls 1.4 and 0.6 health short of that.

**Warden health.** The first fight is at level 4 with a tier 1 weapon, because the tier 2 one is its reward. The last 45% of his health is fought with +15%.
- Now: 990 ÷ 36.5 + 810 ÷ 42.0 = 27.1 + 19.3 = 46.4 s.
- New rate: 43.1 × 1.385 = 59.7, then 68.6 per second. Health = 46.4 ÷ (0.55 ÷ 59.7 + 0.45 ÷ 68.6) = 2,942, rounded to **2,900**. Hard (× 1.6) becomes 4,640.

**Draws, worst case** (12 enemies, Duelist in full gear; the limit is under 150). Each enemy has its own shadow mesh in the code; I assume one draw each.

| After | Sum | Draws |
|---|---|---|
| Today | | 154 |
| PR 1 | 12 shadows become 1: −11 | 143 |
| PR 4 | Skill effect +4, ground marks +1 | 148 |
| PR 5 | Bolts +1 | 149 |
| PR 12 | Worn gear 5 → 1: −4 | 145 |

PR 5 leaves no room to spare. If the shadow saving is smaller, PR 4 must cut its effects.

**Frame rates measured today** (average / slowest 1%)

| | Iso | TERA |
|---|---|---|
| Eight spots, Low, two runs | 115 / 53, 114 / 56 | 125 / 72, 119 / 61 |
| Three camps, Low, iso first | 77 / 31, then 88 / 38 | 84 / 40 |
| Three camps, Low, TERA first | 98 / 42 | 79 / 32, then 96 / 46 |
| Three camps, Medium | 65 / 37 | 65 / 37 |

The eight spots beat the numbers on record (87 / 34 and 83 / 38).

## 8. Decisions for Lior

1. **What does Space do?** The brief says evade. D171, from your Dec 23 playtest, made it the combo button. **Recommended: keep D171**, evades on the mouse (**changes Lior's rule "Space = evasive"**). Or: Space evades and the combo moves to Z. Or: a switch on the settings page.
2. **How strong is Q, and may the Warden's health rise to match?** **Recommended: 2× and 1.7× the combo, Warden 2,900** (changes D128). Or: 1.5× for both, Warden recalculated. Or: the new Q, Warden unchanged and beaten about 40% sooner.
3. **Should damage grow with level?** **Recommended: yes, from the numbers you approved in D142.** Or: from weapons only. Or: no, and enemy health stops growing.
4. **Which head?** **Recommended: pack 45's model on today's body.** Or: finish the second attempt. Or: the whole pack 45 model.
5. **Gear with real shapes?** **Recommended: paint plus fitted pieces, pilot first.** It changes D150: 4 pieces worn instead of 3, and 4,800 triangles instead of 3,500. Or: stay with paint.
6. **May casters and summoners get their own heads?** The budget page says variants are recolours only. **Recommended: yes.** Or: colour and sound only.
7. **TERA camera pulling back in fights?** **Recommended: on, with a switch.** Or: always the wider view. Or: leave it.
8. **Region 1's story and people (D186, D187)** still wait for your yes. **Recommended: confirm both**; PRs 13 and 14 depend on them. Or: change them before PR 13.
