# Performance budget

Every new or changed model, and every task that wires models into the game, is checked against this page.

**Target** (design doc, "Performance"): Low quality holds **60 FPS at 1080p on integrated graphics**, under **150 draw calls** and **150k triangles**.

## How to check

```powershell
# every model against the caps below (exit code 1 = something is over)
godot --headless --path . -s tools/perf/model_report.gd

# the crowd test. Only when no other Godot is running on the PC.
godot --path . -s tools/perf/stress_test.gd -- --enemies=monster:4,caster:1,summoner:1,boss:1 --extras=maiden

# the hero walks the Dusk Coast's road and fights, in both cameras: frame times, and where the slow frames' time went
godot --path . -s tools/perf/walk_test.gd -- --order=iso,tera --from=40 --metres=40
```

A new or changed skill effect: `godot --path . --fixed-fps 60 --quit-after 9000 -s tools/perf/effects_probe.gd -- --role=2|3 --out=<csv> --shots=<folder>` counts its draws and triangles and photographs it in both cameras (add `--coast=40` for uneven ground). At most 4 draws and 4,000 triangles a skill.

Leave the PC alone while these two run. Anything else that draws (a browser, a chat window filling with text) puts 20 to 50 ms frames into them, for as long as it goes on.

`godot` is the Godot 4.8 console executable. Put both results in the PR of any task that adds a model or raises the number of enemies. Change a cap here and in `tools/perf/model_report.gd` together; only Lior approves raising one.

## Per model

| Class | Triangles | Vertices | Texture | Materials | Bones | Files | Clips | Where the triangle figure comes from |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Hero | 12,000 | 14,000 | one 1024² | 1 | 24 | 8 MB | 60 | design doc (~12k) |
| Cultist (melee, caster, summoner, minion) | 8,000 | 10,000 | one 1024² | 1 | 24 | 3 MB | 10 | design doc (~8k) |
| Boss | 12,000 | 14,000 | one 1024² | 1 | 24 | 4 MB | 10 | **Proposal** (asset brief: 10 to 12k) |
| NPC or companion | 10,000 | 12,000 | one 1024² | 1 | 24 | 3.5 MB | 6 | **Proposal** (asset brief: maiden 8 to 10k, Haru ~8k) |
| Prop | 2,500 | 3,000 | one 512² (hero weapons may use 1024²) | 1 | 0 | 1 MB | 0 | design doc (~2k, with slack) |
| Armor piece (helmet, hat, cape, shoulder pad) | 1,200 | 3,000 | one 512² | 1 | 0 | 1 MB | 0 | D195 (was D150): at most 4 worn at once, 4,800 triangles together; 1,200 per piece approved by Lior (Dec 23) |
| Fitted armor (`fit_*` a chest, `glv_*` a pair of gloves) | 1,200 | 3,000 | one 512² | 1 | 24, the hero's own | 1 MB | 0 | D195, D214: counts as one of the 4 pieces. Its second mesh, worn under a cape, replaces the first and isn't added |

"Files" is the `.glb` plus the textures and hand-made clips beside it.

- **One mesh, one material, one texture** per character. Each extra material is at least one more draw call per copy on screen.
- **24 bones**, the shared rig's names and hierarchy (decision D12).
- **Clips** cost file size and memory, not frame time. Ship the clips the game plays.
- Cultist variants share one body mesh. Casters and summoners get their own heads, built into each model inside its 8,000 triangles (D196): `tools/make_cultist_heads.py` frees what a head takes (520 and 702) from the robe, moving it by 4.2 mm at most.

## Per scene

| Limit | Value |
| --- | --- |
| Enemies on screen at once, boss and summoned minions included (**Proposal**) | **12** |
| Plus | the hero and 1 companion or NPC |
| Draw calls on Low | under 150 |
| Triangles on Low | under 150k |

- **Draw calls are the tight one.** Each enemy adds about 4 (3 since D199: all ground shadows are one call). Twelve enemies already use 109, leaving about 40 for the floor, walls and scenery of a real area. Scenery has to be merged or instanced.
- The budget is counted on **Low** (**Proposal**). Medium draws each character a second time for the outline, so its figures are about double: the planned boss fight is 176k triangles on Medium, at 92 FPS.
- Summoners and Aggro Call must not be able to push past 12 enemies.

## Measured (13 Dec 2026)

Intel UHD integrated graphics, i3-1115G4, mains power, 1920×1080, VSync off, 30 s per row, the arena with the autopilot fighting. Enemies could not die and all attacked at once (no attack tokens yet). Other desktop apps were open.

| Scene (plus the hero) | Low avg / 1% low FPS | Low draws / tris | Medium avg / 1% low FPS | Medium draws / tris |
| --- | --- | --- | --- | --- |
| 1 cultist | 207 / 73 | 46 / 26k | 110 / 36 | 50 / 50k |
| 6 cultists | 176 / 104 | 81 / 67k | 99 / 38 | 92 / 131k |
| 6 cultists + boss | 173 / 104 | 93 / 78k | 98 / 38 | 97 / 153k |
| 4 cultists, caster, summoner, boss, maiden | 159 / 91 | 94 / 90k | 92 / 57 | 106 / 176k |
| the same, repeated 6 min later | 158 / 96 | 97 / 90k | 90 / 53 | 106 / 176k |
| 6 cultists, caster, summoner, boss, maiden (9 enemies) | 156 / 94 | 103 / 106k | 89 / 54 | 122 / 208k |
| 12 cultists | 155 / 93 | 109 / 115k | 93 / 44 | 128 / 227k |
| 18 cultists | 135 / 84 | 128 / **163k** | 84 / 50 | **151** / 323k |
| 24 cultists | 124 / 71 | 149 / **211k** | 74 / 42 | **176** / 419k |

- **60 FPS on Low is met in every row**; the worst single frame was 19.8 ms. **The 150k triangle budget is exceeded on Low from 18 cultists** (163k at 18, 211k at 24). Every measured row up to the 12-enemy cap is inside both budgets on Low.
- On Low a frame costs about 0.13 ms more per enemy, mostly animation and hit checks on the CPU. GPU time rose only from 3.0 to 4.0 ms between 6 and 24 enemies, so cutting triangles would gain little today.
- Medium's 1% low is under 60 on this GPU even with one enemy (the design doc's open issue). Medium's 60 FPS target is for a dedicated GPU, which has not been measured.
- 1% lows move a lot with what else the PC is doing. Compare averages first.

**Not covered:** real area scenery and painted floor, summon and bolt effects, boss attack patterns, a dedicated GPU, other PCs. Re-run when the first real area and the packs are in.

## The models on 13 Dec 2026

The new ones are from PR #13. "GPU texture" is memory with the current lossless import.

| Model | Triangles | Vertices | Texture (GPU) | Materials | Bones | Files | Clips (seconds) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| hero (D181) | 10,622 | 7,112 | 1024² (4 MB) | 1 | 24 | 5.2 MB | 44 (128) |
| monster (cultist) | 8,000 | 6,099 | 1024² (4 MB) | 1 | 24 | 2.1 MB | 6 (11) |
| boss_dungeon_1 | 11,000 | 11,000 | 1024² (4 MB) | 1 | 24 | 3.1 MB | 8 (20) |
| boss_bell_warden (2.40 m) | 7,215 | 5,793 | 512² (1 MB) | 1 | 24 | 1.3 MB | 10 (18) |
| cultist_caster | 8,000 | 6,109 | 1024² (4 MB) | 1 | 24 | 2.2 MB | 9 (20) |
| cultist_summoner | 8,000 | 6,242 | 1024² (4 MB) | 1 | 24 | 2.2 MB | 9 (20) |
| shrine_maiden | 9,000 | 10,809 | 1024² (4 MB) | 1 | 24 | 3.0 MB | 4 (17) |
| old_haru | 8,000 | 10,026 | 1024² (4 MB) | 1 | 24 | 3.1 MB | 4 (24) |
| cultist_staff | 1,478 | 1,173 | 512² (1 MB) | 1 | 0 | 0.6 MB | 0 |
| cultist_censer | 1,411 | 1,217 | 512² (1 MB) | 1 | 0 | 0.6 MB | 0 |
| sword | 1,985 | 1,459 | 512² (1 MB) | 1 | 0 | 0.5 MB | 0 |
| buckler | 2,024 | 1,770 | 512² (1 MB) | 1 | 0 | 0.9 MB | 0 |

All are within the caps. None needs new Meshy work.

**Weapons and shields of pack 39** (Dec 23, D182): pikes 848 to 1,152 triangles, blades 700 to 992 on the back and 320 to 612 in the hand, kites 588 to 896; one material and one 512² texture each. Armor props: 320 to 732 triangles.

**Full gear against the starter look**, 12 enemies (9 cultists, caster, summoner, boss) and the maiden, Low, 1080p, same PC. One run that takes turns between the two every 5 s, 30 s each, both in Quickening, the starter look without the weapon's shell of light (as before D183) (`tools/perf/stress_test.gd --gear`):

| Class | Starter look avg / 1% low | Full Amber gear avg / 1% low | Average | Draws / tris |
| --- | --- | --- | --- | --- |
| Guardian | 139.7 / 80.4 | 138.9 / 82.6 | −0.6% | 149 / 128k |
| Duelist | 138.9 / 76.8 | 139.1 / 73.8 | +0.2% | 166 / 126k |

Putting a weapon on for the first time takes 11 to 60 ms, once, in the bag window; the version for the drawn hands loads then too, not in the fight.

Optional savings, free and not needed now:

- **hero:** 21 of its 44 clips (about half of its animation keys) are named in neither `assets.cfg` nor `config/hero_moves/*.cfg`. They only feed the F1 Lab pickers.
- **caster and summoner:** each carries the other's cast clip and an unused `cast_alt`. Drop them when wiring in.
- **Textures:** importing as VRAM-compressed would cut each 1024² from about 4 MB to under 1 MB. Texture memory peaked at 78 MB, so check the look before changing it.

## The Dusk Coast (Dec 23)

Eight spots on the island with their camps awake and hunting the hero, Low, 1080p, same PC, other programs open. A second to settle and three measured at each (`tools/godot.ps1 res://scenes/dusk_coast.tscn '--' --story-film --only=perf`, about a minute):

| Camera | Average / 1% low FPS | Worst frame | Most draws / triangles |
| --- | --- | --- | --- |
| Isometric | 87 / 34 | 59 ms, the first camp waking | 72 / 43k |
| Over the shoulder | 83 / 38 | 27 ms | 122 / 73k |

- Every spot but one averaged over 60. The crab cove over the shoulder (9 enemies) gave 51 in one run while other programs filled the processor, 65 in another, and 71 to 88 in four rounds of its own; with its camps asleep it gave 109 to 114.
- **The 1% low is under 60 where a camp fights.** Nine enemies cost about 4 ms a frame there, more than the arena's 0.13 ms each.
- Without the loading card's warm-up, the first camp's waking took 463 ms.

## The stutter, before and after (D199, Dec 23)

`tools/perf/walk_test.gd`: 40 m of the coast road, two camps on the way, the hero killing what he meets, Low, 1080p, VSync off, same PC, nothing else running. Before is `main` at e618cc9. The two versions took turns, a fresh start for every walk, two walks each per camera, 22 seconds a walk.

| Camera | Before: average / 1% low | Worst frame | Over 16.7 ms | Over 33 | After: average / 1% low | Worst frame | Over 16.7 ms | Over 33 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Isometric | 109 / 42, 99 / 39 | 74, 73 ms | 15, 36 | 4, 3 | 111 / **69**, 100 / **62** | 24, 25 ms | **1, 4** | **0** |
| Over the shoulder | 105 / 38, 103 / 44 | 77, 67 ms | 19, 17 | 4, 3 | 105 / **65**, 99 / **66** | 21, 21 ms | **2, 1** | **0** |
| Isometric, 1.5 s after loading | 94 / 27 | 101 ms | 12 | 3 | 104 / 45 | 37 ms | 8 | 1 |
| Over the shoulder, 1.5 s after loading | 97 / 29 | 88 ms | 18 | 3 | 99 / 45 | 40 ms | 9 | 1 |

The PC runs faster or slower from hour to hour: an earlier round gave 124 to 130 on average for both versions, `main` 57 and 64 at the 1% low. Compare only walks that took turns.

What the slow frames were: a camp's monsters being made as the hero came near (45 to 71 ms in one tick), pictures that came 10 to 20 ms late in the second camp's fight (fewer since the effects and letters are drawn beforehand; most of the late frames left are these), and ticks that were slow all along (character movement on the island's collision, and sounds starting). A usual frame's ticks went from 2.0 to 1.5 ms.

- **The first ten seconds after loading are the weak spot left:** 45 at the 1% low with a worst frame of 40 ms (27 and 101 ms before). Probably the graphics driver, still working on the new shaders for a few seconds after they are first drawn; not proven.
- The averages barely move: this was about single frames, not about load.
- The loading card takes 1.2 s (0.3 before) and the game holds 206 MB (148).

**The crowd test**, 12 enemies (9 cultists, caster, summoner, boss) and the maiden, full gear, Low:

| Class | Draws before | Draws after | Average / 1% low before | After |
| --- | --- | --- | --- | --- |
| Duelist | 153 | **142** | 122 / 68 | 125 / 78 |
| Guardian | 144 | **129** | 120 / 73 | 120 / 67 |

The 1% lows of this test move by about 10 between runs, so only the draws are a result.

## The skill effects (D202, Dec 23)

What one skill puts on the screen at its busiest, on three enemies, sparks and ground mark included (`tools/perf/effects_probe.gd`; the same in both cameras, give or take 50 triangles):

| Guardian | Draws | Triangles | Duelist | Draws | Triangles |
| --- | --- | --- | --- | --- | --- |
| Thrust combo | 3 | 222 | Blade Combo | 3 | 298 |
| Shieldquake (D209, Dec 24) | 1 | 871 | Crystal Flurry | 4 | 956 |
| Breakthrough | 2 | 136 | Passing Cut | 3 | 516 |
| Guardian's Roar | 2 | 1,592 | Blade Spiral | 3 | 802 |
| Shield Bash | 2 | 266 | Leaping Slash | 3 | 1,084 |

Shieldquake's version that breaks the ground, kept for an upgrade, takes 3 draws and 1,082 triangles.

A skill's mesh is drawn anew at most 60 times a second. The slowest single drawing of each took 0.1 to 2.7 ms in the last runs. In earlier ones, while the probe was saving a photograph every frame, one took 12 ms and two took 6 to 8.

**The crowd test** against the version before (12 enemies and the maiden, Low, the two versions taking turns, two rounds, starter look and full gear averaged):

| Class | Most draws before | After | Average / 1% low before | After |
| --- | --- | --- | --- | --- |
| Duelist | 146 | 144 | 119 / 64 | 116 / 63 |
| Guardian | 132 | 132 | 115 / 60 | 114 / 61 |

- **No clear cost.** The averages differ by 1 to 3%. The PC itself slowed by about 10% during the second round, for both versions, and single runs of the Duelist differed by up to 11%.
- The most draws, 144, are inside the 148 the revamp plan allowed after this step.
- **The walk** on the coast road is unchanged: 102 to 108 FPS before and 105 to 111 after, 61 to 66 at the 1% low before and 64 to 69 after, no frame over 33 ms in either.

## Enemy heads and flying bolts (D203, Dec 24)

The crowd test against the version before (12 enemies and the maiden, Low, taking turns, two rounds). The caster and summoner now throw bolts in it; before, they swiped.

| Class | Most draws before | After | Average / 1% low before, round 2 | After |
| --- | --- | --- | --- | --- |
| Duelist | 149 | 148 | 124 / 69 | 124 / 69 |
| Guardian | 131 | 135 | 122 / 68 | 119 / 65 |

- **No clear cost.** All bolts in flight are one draw call, and only while one flies. The most, 148, is inside the 149 the revamp plan allows.
- Only round 2 is compared for speed: in the middle of round 1 the PC went from about 95 to 122 FPS, whichever version ran.
- **The walk** on the coast road is unchanged: 126 to 130 FPS before and 122 to 129 after, 80 to 92 at the 1% low before and 83 to 92 after, no frame over 33 ms in either.

## The fight view over the shoulder (D204, Dec 24)

The crowd test over the shoulder (`--tera-cam`) against the version before: 12 enemies and the maiden, Low, taking turns, two rounds, starter look and full gear.

| Class | Most draws before | After | Most triangles before | After | Average / 1% low before | After |
| --- | --- | --- | --- | --- | --- | --- |
| Duelist | 162 | 153 | 120k | 141k | 96 / 52 | 94 / 51 |
| Guardian | 136 | 140 | 121k | 143k | 98 / 50 | 93 / 49 |

- **It costs 2% of the average for the Duelist and 5% for the Guardian.**
- **The Duelist in full gear is over the 150 draws over the shoulder**, before (159 and 162) and after (151 and 153). The steps before this one ran the crowd test only in the isometric view. Run it in both.
- **One enemy at a time shows through the hero.** Each outline draws him twice more, about 22,000 triangles for the largest. With one for every enemy winding up in the hero's direction, the same test reached 252,000.
- **Isometric:** 129 to 142 draws in four runs, 126 to 141 before. One earlier run reached 154 and it did not happen again; the cause is not known.
- **The walk** on the coast road over the shoulder, measured before the outline was limited to one: 101 to 108 FPS before and 104 to 106 after, 60 to 64 at the 1% low before and 65 to 68 after, no frame over 33 ms in either.

## Gear that fits his body (D214, Dec 24)

The Guardian's Tier 1 set (helmet, chest, painted boots) against the version before, which wore the old helmet and shoulder pads.

- **Putting the set on** takes 1.1 to 2.0 ms on the game's thread, against 19 to 21 ms before (37 ms the first time). The pictures and models are fetched on another thread, and he keeps his old gear for the few frames that takes.
- **Draws**, standing alone:

| View | Without armor | The new set | The old set |
| --- | --- | --- | --- |
| Low, isometric | 38 | 40 | 41 |
| Low, over the shoulder | 46 | 48 | 49 |
| Medium, isometric | 41 | 45 | 47 |
| Medium, over the shoulder | 49 | 53 | 55 |

- **The crowd test** (12 enemies and the maiden, Low), what the set costs within one run:

| Version, view | Starter look: average / 1% low, most draws | The set on |
| --- | --- | --- |
| Before, isometric | 85 / 46, 112 | 80 / 41, 105 |
| After, isometric | 67 / 39, 106 | 67 / 39, 111 |
| Before, over the shoulder | 71 / 41, 114 | 72 / 45, 119 |
| After, over the shoulder | 77 / 43, 111 | 79 / 42, 119 |

- **No measurable cost.** Compare across a row, not down a column: other work was running on the PC, and its speed changed between the runs.

## Every set has a shape (D215, Dec 24)

A full Tier 2 set with gloves: helmet, chest, gloves and painted boots. All pieces are sewn into one mesh with one 1024 px picture.

- **Draws**, standing alone: one more than without armor for the set, and one for the leaves of a better rarity.

| View | Without armor | Full set, either class |
| --- | --- | --- |
| Low, isometric | 38 | 40 |
| Low, over the shoulder | 46 | 48 |
| Medium, isometric | 41 | 44 |
| Medium, over the shoulder | 49 | 52 |

- **Putting a set on** holds the game's thread for 1.5 ms in the middle case and 4.0 ms at most, over 12 sets worn for the first time. He shows it 63 ms later in the middle case, 164 ms at most.
- **The worst frame in the 70 after it** is 12 ms in the middle case, against 7 ms with nothing put on. The largest was 31 ms, and 26 ms with nothing put on, so that one is the PC.
- **The crowd test** (12 enemies and the maiden, Low), what the set costs within one run:

| Class, view | Starter look: average / 1% low, most draws | The full set |
| --- | --- | --- |
| Guardian, isometric | 109 / 56, 106 | 112 / 64, 110 |
| Guardian, over the shoulder | 108 / 61, 116 | 110 / 63, 115 |
| Duelist, isometric | 112 / 57, 105 | 98 / 57, 110 |
| Duelist, over the shoulder | 107 / 56, 124 | 113 / 68, 121 |

- **The Duelist's isometric row was run three times,** because the first showed 13% less with the set on. The next two showed 4% less (118 / 65 against 113 / 60) and 3% more (107 / 58 against 110 / 60), so there is no steady cost. The largest draw count of the three was 123.
- **The Duelist in full gear is now under 150 draws over the shoulder** (121). After D204 it was 151 to 153.

## The whole of Tide Cave (D216, Dec 24)

Astra's cave (packs 15 and 29) with every room's packs, the Warden and Shiori, at Low, VSync off, the Guardian standing among the room's first pack with all of it awake. One run on Lior's PC.

| Room | Isometric: average / 1% low, draws, triangles | Over the shoulder |
| --- | --- | --- |
| 1 Landing | 92 / 48, 79, 91k | 91 / 45, 97, 152k |
| 2 | 100 / 75, 83, 86k | 113 / 76, 95, 137k |
| 3 Causeway | 95 / 18, 87, 120k | 100 / 69, 114, 181k |
| 4 Cistern | 109 / 73, 87, 83k | 105 / 74, 98, 143k |
| 5 Nave | 78 / 57, 80, 114k | 87 / 52, 106, 154k |
| 6 Shrine | 111 / 74, 67, 50k | 118 / 79, 73, 64k |
| 7 Sea-Gate, the Warden awake | 111 / 74, 79, 59k | 117 / 75, 78, 45k |

- **Inside the budget in both cameras**: at most 114 draws of 150, 181,000 triangles.
- **A pack that falls, the next one coming in and a chain that sinks** cost no slow frame: the worst was 18 ms.
- **Everyone is made behind the loading card**, 2.9 to 4.7 s for the scene and its packs, then 0.3 to 1.1 s to draw every room once in both cameras. Those who wait for their room are asleep, off the screen and out of the physics.
- **What not to do:** with all 30 enemies of the cave awake at once the same rooms ran at 49 to 101 FPS with frames of 216 and 315 ms. Rooms wake one at a time.
- **The camera's reach over the shoulder** is 62 m, and haze closes the view at 58 m. Pulling it in to 42 m saves 6 to 9 draws and 13,000 to 21,000 triangles, with no steady gain in frames per second (-24, +21 and +12 in the three rooms tried).
- **A weapon from the bag** goes into his hand in 2 to 4 ms, against 44 to 84 ms the first time before: its model is read on another thread as soon as it is in the bag.
- **One slow frame is not explained.** Room 3's first fight had a single frame of 175 ms in two of three runs, both times as Shiori put out the first burn, and none over 40 ms in the third. Timed alone in two more runs, the text, ring, sound, line and cast of that moment took no frame over 35 ms.

## The longer Tide Cave (D229, Dec 24)

81 enemies instead of 31, in packs that come one after the other, never more than 7 at once. Played by `tools/cave_run.gd --cave-perf` in a window at Low, VSync off, as the Guardian on Lior's PC. The figures are the peak of a whole fight, not of a pack standing still as in the table above.

| Room 5 | Average / 1% low FPS | Worst frame | Most draws / triangles |
| --- | --- | --- | --- |
| Over the shoulder, one pack only | 129 / 77 | 39 ms | 145 / 153k |
| Over the shoulder, four packs, the fallen still drawn | 117 / 65 | 48 ms | 159 / 227k |
| Over the shoulder, four packs, the fallen hidden | 126 / 72 | 42 ms | 138 / 153k |
| Isometric, four packs, the fallen hidden | 130 / 77 | 38 ms | 125 / 117k |

- **An enemy that has dissolved is hidden** (`Monster._tick_dead`). It was invisible but still drawn, so every pack that fell added to the next one.
- **Under 150 draws in both cameras. Triangles are 3,000 over the 150k budget over the shoulder**, as they were with one pack.
- **The loading card takes no longer**: scene and packs were made in 1.3 to 3.3 s.
- **Not repeated:** the first of six runs over the shoulder had frames of 215 to 293 ms in room 5 and one of 347 ms in room 2. The five after it logged every frame over 100 ms and had none.

## What the rooms of Tide Cave tell (D217, Dec 24)

Draws and triangles at Low, one picture each, the packs standing where they wait.

| Moment | Isometric | Over the shoulder |
| --- | --- | --- |
| Room 3, the flood up | 79, 125k | 81, 75k |
| Room 4, one lamp lit | 72, 74k | 77, 86k |
| Room 5, the walkers bowing | 77, 152k | 80, 123k |
| Room 6, the three hooks | 72, 61k | 78, 64k |
| Room 6, Shiori's talk | not measured | 32, 73k |

- **The flood** is two flat sheets with one shader, drawn only while the water is up.
- **The lamps that are out** are the scene's own shader with a few more lines, so they cost no draw. The one that burns adds a glow, one draw.
- **The kneeling walkers** play one baked clip, and their animation sleeps while they kneel still.

## The coast road's sights and lamps (D218, Dec 24)

`tools/perf/walk_test.gd` from 200 m on, where the packs stand closest: 70 m of road with up to 10 enemies awake, on Low.

| | Isometric, before | after | Over the shoulder, before | after |
| --- | --- | --- | --- | --- |
| FPS, average / 1% low | 81 / 53 | 84 / 45 | 88 / 55 | 98 / 60 and 97 / 62 |
| Worst frame, ms | 37 | 38 | 25 | 33 and 22 |
| Most draws | 89 | 96 | 129 | 142 and 139 |

- **Inside the budget of 150 draws**, with little to spare over the shoulder in a big fight. That is what sets the haze: closing at 32 m the same walk drew up to 154, at 34 m 155 and at 42 m 175. At 30 m it draws up to 144.
- **One draw for the 16 new lamps**, one for each sight in view, and one each for all the burning papers and all the glows: another lamp that catches costs none.
- **The frame rates say little about the change itself.** Two more runs after it, while other programs worked, gave 73 FPS; compare the draws.
- **How long scenery hides him:** `tools/coast/hidden_check.gd` (about a minute, needs a window) stands him every 0.85 m along the road in the isometric view and measures how much of him shows. 1 of 475 spots hides him, behind the shrine's statue, for 0.25 s at a walk. It exits with 1 past half a second.

## The minimap and the map (D219, Dec 24)

The same 70 m of road as above, from 200 m on, with up to 10 enemies awake, on Low.

| | Before | With the minimap |
| --- | --- | --- |
| Over the shoulder, FPS average / 1% low | 98 / 60, 97 / 62 | 97 / 61 |
| Most draws | 142, 139 | 147 |
| Isometric | 84 / 45 | 101 / 64 |
| Most draws | 96 | 101 |

- **The minimap costs three draws** in every place tried (72 with it and 69 without on the beach, 147 and 144 at the Sea-Gate): the island, the frame with all its marks, and the place's name. The island is one picture that a shader moves, so walking redraws nothing but the marks.
- **Every mark and the frame are on one sheet**, so another foe or lantern on it costs no draw. Keep new marks on that sheet.
- **Over the shoulder 3 draws are left** of the budget of 150 in the biggest fight on the road. The next thing that is drawn there has to save as much elsewhere.
- **The two pictures** take about 15 MB of video memory with their smaller sizes.

## Music (D220, Dec 24)

The same 70 m of road, over the shoulder, on Low, one after the other on a quiet machine: **104 FPS, 67 at the 1% low with music; 104 and 63 without it.** Isometric with music: 102 and 60. A track is an OGG of about 2 MB that the sound thread decodes while it plays, so it costs no measurable frame time.
