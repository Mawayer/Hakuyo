# 9. Art style and design system

## The look

**A painting come alive.** Low-poly 3D chibi characters with hand-painted textures, soft light bands and permanent dusk, with warm pools of light at shrines and lanterns.

| | |
| --- | --- |
| Main reference | Lunarium |
| Feel references | Tera, MapleStory, Sea of Stars |
| Setting | Japan-inspired: temples, torii, pines, mist, sea caves |
| Mood | Grieving, quiet, a little absurd |
| Avoid | Photorealism, gore, neon clutter, noisy floors |

**Known gap:** today's arena is pale sandstone on lavender, too bright for the tone. The dark pass is phase 2 of the roadmap.

## Chibi proportions

![The Ward in the game, from the front, the back and the isometric camera. Large head, small body, mitten-simple hands.](img/guardian.jpg)

- Large head, short limbs, simple hands. The silhouette must read at about 118 pixels tall.
- **Each kind of cultist has its own outline, from every side:** a round hood, a tall split hood (caster), a wide bell frame (summoner). **Built** (D196). `tools/perf/silhouettes.gd` draws them in black; the sheet and a quiz are in `Deliverables/design/revamp/silhouettes/`.
- Weapons are slightly oversized so an attack reads from the camera.
- Danger comes from posture and proportion, not detail. Bosses are stretched; cultists are small, bell-shaped and slightly silly.

| Character | Height | | Object | Size |
| --- | --- | --- | --- | --- |
| Hero | 1.20 m | | Pike | 1.10 m |
| Cultist | 1.15 m | | Duelist's blades | 0.496 m |
| Elite | 1.38 m | | Kite Shield (Astra's) | 0.46 m |
| Bell Warden | 2.40 m | | Shield in the game today | 0.36 m, kite |
| Shiori | 1.18 m | | Floor grid | 1 m |
| Breaker Crab | 0.72 m | | | |

## The Ward's model

**Built** (D181), with a new head, **Built** (D212). The Shrine-Stitched Castaway, from Neon's pack 45:

| Part | What it is |
| --- | --- |
| Hair | Silver-white, in pointed locks that hang close to the head, with a strand on each side of the face. The fringe leaves both eyes free. Few, thin ink lines |
| Face | A round chibi chin that ends in a soft point, big amber eyes (15.5% of the head's height) under a heavy lash, a small raised nose, a nearly straight mouth, a soft blush |
| Clothes | Cross-wrapped haori with a slit at the back, wide sleeves with indigo cuffs, a rope belt with a brass buckle, cuffed boots |
| Scarf | A thick wrap and two flat tails down the back. The longer one carries a small stitched Hakuyō leaf; what it means is left to the story |
| Cost | 11,715 triangles (limit 12,000), one mesh, one material, one 1024 px texture, 24 bones |

**In the shade his skin stays warm and his hair silver**, where both used to turn violet. **Built** (D206, D212). Shaded skin sits near hue 16° and must stay between 5° and 40°; the clothes keep the violet shade of everything else. The model marks which of its parts are skin and hair, and a new head has to carry those marks: `tools/hero_rebuild/new_head/build.py` makes them itself. Other people and Shiori still have the violet shade.

![The hero in the shade, before above and after below: on Dusk Coast in both cameras, from the side, and in the cave.](img/warm-shade.jpg)

Sheathed weapons lie outside the tails and beside the hair and helmet; over a cape they move 7.5 cm further out. The Duelist's grips stand off his back, below the hair, and the blades lean in to him (D212). The pike stands upright on his back: its lower end on the small of his back, its shaft on the back of his head, blade up. It follows his head as he moves and makes room for each helmet, hat and cape. **Built** (D221). The scarf's tails bend with the coat under them and end above the heels of a run. **Built** (D211). `tools/gear_art/tail_check.py` measures both.

![The Guardian before above and after below: the pike across his back and upright on it, without a helmet and with one, in the isometric view and running.](img/pike-upright.jpg)

**Helmets, headbands and hats** are fitted to the hair of the model in the game, by `tools/gear_art/fitted.py` (helmets, headbands) and `make_props.py` (hats). Run both again after any change to the hair, then `tools/hero_rebuild/new_head/clear_paint.py`, which keeps armor paint off the head. **Built** (D212).

![The two helmets, the two headbands and the two hats on the new head, from the front, the side and the back.](img/hats.jpg)

New armor is painted in body coordinates with `tools/hero_rebuild/`, never by hand on the texture sheet.

## Character colours

| Character | Palette |
| --- | --- |
| The Ward | Silver-white hair `#CBCFD9`, amber eyes `#E89A28`, **crimson scarf** `#C82E2C`, ivory haori `#EFE6D5`, indigo bands `#263750`, rope and leather browns `#7B4E32` |
| Cultists | Dark cloak, red trim, white skull mask |
| Shiori | White veil and robe, black hair, deep teal skirt |
| Guardian effects | Cream `#FFF8DE`, pale gold `#FFD37F`, amber `#FF9E42` |
| Duelist effects | Ice `#74E9FF`, silver `#DCFCFF` |

The hero must always stand apart from the cult: light against dark.

## Colour means something

This is the most important rule in the design system. A colour keeps its meaning everywhere. Two places break it today: Burn damage uses the enemy-crit orange, and the cinder caster's bolt is orange too.

| Meaning | Colour |
| --- | --- |
| Cult magic, ordinary warning | Violet `#9E42FF` |
| Boss slam, heavy corruption | Red `#F52942`, always with a **dashed** rim |
| Your crit | Gold `#FFD159` |
| Weapon awakening, mended gear | Kintsugi gold `#FFD65A`, core `#FFF5C2` |
| Regular heal | Jade `#5EE89C` |
| Emergency heal | Mint `#8DFFBE` |
| Cleanse | Seafoam `#A6F5D4` |
| Blocked hit | Pale steel `#C7E0FA` |
| Damage to you | Soft red `#FF7380` |
| An enemy's crit on you | Orange `#FF944D` |
| Burn badge | Ember `#FF3B1F`, close to the danger red |
| Your finisher | Hot pink-red `#FF3873` |

- Never use violet or dashed red for something harmless.
- Never rely on colour alone. The red slam is also dashed, and heals also use leaves.

## Warnings on the floor

| Shape | Used by |
| --- | --- |
| Sector | Cultist swipe, Claw Sweep, Twin Toll Reap |
| Lane | Sea-Gate Lunge. A caster's or summoner's bolt: **Built** (D203) |
| Ring | Crimson Bell Slam, Echoing Toll |

A violet fill grows to a bright edge and flashes at the strike. The shape matches the real hit area, measured from the animation. In a mixed pack each monster shows its own shape (**Built**, D203; before, all showed the shape of the one made last). High-contrast telegraphs are a **Planned** accessibility option.

## Effects

- **Quiet until contact.** Light effects while moving, a clear burst at the hit, then gone.
- **Guardian:** weight. Stone seams, shock rings, warm gold, a shield crest.
- **Duelist:** edges. Thin arcs, crystal shards, icy light.
- **Trails follow the real blade,** never a generic arc.
- **Warnings stay on top.** An effect may never hide a telegraph.
- A cultist dissolves into violet motes.
- Effects should get brighter as the weapon grows; see [chapter 5](05-progression.md).
- Limits per skill: 4 draw calls and 4,000 triangles. `tools/perf/effects_probe.gd` measures and photographs every one.

**Built** (D202): Astra's painted effects (pack 20) are in the game for every skill of both classes, and drawn the same way in both cameras.

![The skills' effects on the coast. Top row, Guardian: Shieldquake as it lands and a moment later, Guardian's Roar over the shoulder, Shield Bash. Bottom row, Duelist: Crystal Flurry's fan, Blade Spiral, Leaping Slash's landing over the shoulder, Passing Cut.](img/effects.jpg)

| Skill | What you see |
| --- | --- |
| Thrust, Blade Combo | A glint along the pike. The blades' own wakes, and an X on the last hit |
| Shieldquake | One gold shockwave out to the real reach, and sparks off the shield's rim (D209) |
| Breakthrough, Passing Cut | A low wake and dust behind the run. Chevrons on the pike's hits; the two real cuts of the blades |
| Guardian's Roar | A ghost knight at the hero's back and rings that run out to the real reach |
| Shield Bash, broken guard | The shield's crest thrown forward. The crest in pieces |
| Crystal Flurry | A needle of ice per cut, then the wide crystal fan and its frost |
| Blade Spiral, Leaping Slash | The blades' rings, ice for the right hand and blue for the left. A ring of ice at the landing |

- **Sparks grow with the hit:** 8 for a light one, 20 for a heavy one, 26 for an explosive one. Heavy and explosive hits also raise dust.
- **The ground remembers only Crystal Flurry:** its frost stays for 1.5 s. Marks always lie under the enemies' warnings.
- **Kept for an upgrade of Shieldquake** (D209): a flash on the floor, cracks of gold light, dust, and dark cracks that stay for 1.5 s. It is built and tested, and nothing in the game turns it on yet.

![Shieldquake in both cameras. Top row: as it is now. Bottom row: the version kept for an upgrade.](img/shieldquake.jpg)
- Rings and marks stop at walls, and end where the hit ends.

## Interface

### On screen during play

**Built** (D153, Astra pack 38). Dark leather panels with bronze edges, stitched straps and small gems, and one font, **Bitter** (SIL OFL). Everything is laid out on a 1920 × 1080 canvas that scales whole, so it looks the same from 720p to 4K and in both cameras.

| Element | Colour or size |
| --- | --- |
| Hero panel, top left | Portrait (his own model's face, D212), class, gold "Awakened" once the weapon is |
| Level | A tag under the portrait, "Lv. 4" (D169) |
| HP bar | `#C7423F`, 330 × 28 px, numbers inside; its rim beats at 25% and below |
| Guard bar, with a shield only | `#849CA5`; broken `#D47739` with a mark where blocking comes back (30%) |
| What a bar just lost | Amber `#E5B681`, held, then drained |
| Burn tag | Seconds left, under the hero panel |
| Quickening | A pill under the hero panel with icon, name, seconds and a bar in the glow's `#3B8BFF` (the name in the lighter `#7CC2FF`, to read on dark); the seconds turn gold for the last 5 |
| Shiori's strap | Name in soft jade `#ACDCC4`, how close her emergency mend is, her cast. What she says stands under it, never over the fighters (**Built**, D213) |
| Boss panel, top centre | `#AC3540`, 702 px bar, percent, gem and tag at the 45% phase line; lost letters of the name stay blank |
| Every other enemy | Name and a 130 px bar over its head, `#CD5042`, only once it is hurt or fighting (**Built**, D213). In a crowd the nearest names win, and no name is written over someone else's body; every bar stays |
| Skill belt, bottom centre | 80 px tiles, see below |
| EXP bar, under the belt | Bronze `#BF8841` in ten parts, with the numbers beside it. A gain runs up, a death's loss trails in amber, a new level flashes (D169) |
| Coins, right of the EXP bar | Pack 38's coin stack and a gold number that counts up; what you just got floats above it (D169) |
| Level banner, upper middle | "Level 5" in gold on a dark band for 2.6 s; in the story, the new HP under it, and the skills it opened (D169, D172) |
| Potion slot, left of the skill belt | The potion `G` would drink now, how many, and the wait as a sweep with seconds. Its key is gold when the potion is pinned (Built, D178) |
| Meal | A pill under the hero panel: the food, *Max HP +5*, the time left (Built) |
| Finds, lower right | Up to five lines with icon and name, gear in its rarity's colour; a full bag says *left behind* in `#FFAB91` (Built, D179) |
| Combo counter, left | 64 px gold number, "HITS" |
| Keys worth knowing | Bottom corners, as keycaps. The test keys at the right are only in the arena |
| Text | Paper `#FFF2D5`, gold `#EDC083`, muted `#D0BFAD`; nothing under 10 px on a 720p screen |

**The minimap** (**Built**, D219) sits at the top right in the pack's compass frame, on the island only. North is up.

| On it | How it looks |
| --- | --- |
| The hero | A paper arrow that points where he faces, always in the middle |
| Foes within 38 m | Red dots |
| Lanterns | Amber when lit, grey when dark |
| The followed quest | A gold diamond with a beating ring. Out of reach, a gold pointer waits on the rim |
| Other quests | A pale diamond; `!` where someone has a request, `?` where one can be handed in |
| The walkers who carry Sachi's bells | A ripple, for anyone who plays without sound |
| Below it | The name of the place he is in |

It hides in talks, scenes and windows. Slow and stun icons are Planned.

**The HUD is made of pieces** (**Built**, D230; no menu for it yet). Each can be moved, sized from half to double, and hidden by itself, and keeps its place in `user://hud.cfg`. Without that file everything stands as in the table above. The pieces are `hero`, `status` (burn, Quickening, meal), `shiori`, `boss`, `skill_bar`, `potion`, `exp` (with the coins), `hints`, `minimap`, `quests`, `combo`, `pickups`, `notes` and `level_up`. The crosshair and the bars over enemies aren't among them: they belong to the camera and the enemies. Those bars keep clear of the hero, Shiori, boss and minimap pieces wherever they stand.

### Skill icons

**Built** (D144), on pack 38's belt (D153). Astra pack 37: 14 icons at 256 px, shown in [chapter 3](03-classes-and-skills.md). Every class has a belt at the bottom of the screen with each skill's icon and key; the Wanderer's has two tiles, Fist Combo and Roll.

| Tile | Means |
| --- | --- |
| Grey, sweep and seconds | Cooling down; it flashes when it comes back |
| Grey with a tag | Can't be used now, and why: *Block*, *Broken* |
| Grey with a padlock | Not learned yet; a small gold tag says the level, *Lv 4* (Built, D172) |
| Gold edge, breathing, and a bar above | The combo's next skill, with the time left (**Built**, D208) |
| Grey with a pale bar above | The combo's next skill, still cooling down |
| Blue edge `#3B8BFF`, bar above | Quickening is running; the sweep is its cooldown |
| Two small bars above | The Duelist's roll charges |

| | Ground | Frame |
| --- | --- | --- |
| Guardian | Oxblood | Bronze corners with rivets |
| Duelist | Coastal blue | Steel, paired corner cuts |
| Shared (Quickening) | Blue, matching its glow (Astra drew it olive) | Small diamond corners |

Plain steel and leather with no glow, because bright colour is saved for upgrades. Bold dark outlines, flat shading, one clear action each. They must read at 48 px, and in grey while cooling down. Keep key labels out of the art, because keys can be remapped.

### Quickening's glow

**Built** (D183; it was on the whole hero in D155). Only the weapon lights up: the pike, or both blades, in the hand or on the back. Body, clothes, armor and shield stay as they are. The weapon turns `#3B8BFF` from the edges in and breathes slowly, inside a soft blue shell with light running from grip to tip. From Medium quality up its outline turns the same blue. It costs one draw call per weapon while it runs and no light (`weapon_aura.gdshader`, and `quickening_glow` in `toon.gdshader` and `outline.gdshader`). It is a deeper blue than the Duelist's ice (`#74E9FF`), so the two don't mix.

### The combo hint

**Built** (D208). The hint is on the skill's own icon and nowhere else. It replaces the "Available combos" card and the tile beside the hero (D171): the card drew the eyes away from the fight, and the tile covered it.

![The combo hint on the skill bar](img/combo-hint.jpg)

| Combo | Tile that lights up | Gives | Time |
| --- | --- | --- | --- |
| Guardian: blocked hit | Shield Bash | A counter | 3.0 s |
| Guardian: third hit, C or Shield Bash | Shieldquake | It comes out fast | 0.8 s |
| Duelist: third hit or C | Blade Spiral | Half its cooldown | 0.8 s |

- One skill at a time; a block comes before the rest. The Roar and Crystal Flurry are never shown.
- As the combo opens the tile flashes, then breathes in gold, with a bar above it running down. It flashes again when the skill is cast.
- Cooling down, it stays grey with a pale bar, and it lights up if the skill comes back in time.
- No text appears during a combo. Where the card was, the screen always says **K Skills**, the key of the skill window.
- **F3 → Combo hint** turns it on or off; the choice is remembered.
- It is hidden while the hero is hurt, guard-broken or dead.

### Skill window (K)

**Built** (D154), in pack 38's look and its mockup. TERA-style: a plain list, no tree.

| Part | Rule |
| --- | --- |
| Opens and closes with | `K`; Esc or its button closes it, without pausing |
| Behind it | The game runs on. The hero can walk; clicks (evades on a mouse button too) and skill keys wait |
| Panel | 1130 px wide on a `#0C0D1AC9` scrim, one 91 px row per skill |
| Each row | 70 px icon, name, one sentence, cooldown or cost, and the key it is on now |
| Locked skill | Grey icon under a bronze padlock, *Locked* and what unlocks it in gold. Its skill-bar tile has the padlock too |
| Quickening | The last row, its name in `#7CC2FF` |
| Free space | 120 px between text and numbers, for the later glyph-style tweaks |

To see the locked look in the arena: **F3 → Skill locks: By level**, and set the arena's level.

### Inventory (I)

**Built** (D176). Dark planks, a red cloth banner and cloth tabs inside pack 38's bronze frame. Item icons are Astra's pack 41.

| Part | Rule |
| --- | --- |
| Left | The hero in what he wears, on a deck at dusk; drag to turn him. Six gear slots around him, four looks under him, and the totals: HP as it is now, ATK, DEF, crit, guard. HP turns `#FFAB91` at a quarter, and a hit lights the frame red |
| Right | Tabs: Bag, Materials, Quest items, Looks. Coins, slots used and Sort below |
| Empty slot | A faint picture of what goes there. Slots a bag upgrade opens have a padlock |
| Gear | Its rarity's frame, and its tier in the corner. Blank stays dark so the rare ones stand out. Another class's piece is dimmed |
| Card beside the mouse | Name in the rarity's colour, stats, the difference from the worn piece in `#ACDCC4` or `#FFAB91`, and what a click does |
| Dragging | The picture follows the mouse and whatever takes it, the hero too, lights up in gold. Esc or a right click lets go. Outside the window it says *Let go to throw it away* |
| HUD | The hero frame, key hints and other corner pieces hide while it is open |

### Other screens

All in pack 38's look. The quest log, tracker, shop and dialogue box are **Built** (D186); the map is **Built** (D219).

| Screen | What it shows |
| --- | --- |
| Quest log, `J` (D167) | Styled like Haru's ledger: story quest first, goals, rewards, and the papers you found |
| Quest tracker (D167) | Right edge, on a dark backing: the followed quest, its step and an arrow. Under the minimap (D219) |
| Map, `M` (D164, D219) | The painted island with its places' names, the hero's arrow, the lanterns, every quest's mark and a legend. Pointing at a mark tells what it is; a click follows the quest, or travels to a burning lantern in 1.2 s. Not in a fight, and a fight that starts on the way stops it |
| Shop (D162) | Buy, Sell and Reforge, each item with its stats |
| Dialogue box | The speaker's name in gold, short lines, answers to pick. No portraits yet |
| Loss at the Warden | How far he fell in percent, your best, and one tip |
| Boss chest | The odds of each rare, shown before you open it |

![The painted map, and the minimap in three places: the beach, the meadow with three packs near, and Pine Shore Shrine.](img/map-window.jpg)

The map's picture is painted from a photo of the real island from above, so everything lies where it is. The way it is painted is a **Proposal**: Astra's own map can replace it, as one picture of the same view.

Still to come: portraits, and settings with remapping, text at 100 / 125 / 150% and high-contrast telegraphs.

## Armor on the hero

**Built** (D150, D180). Armor uses the hero's own model, in three layers:

| Layer | Used for | Limit |
| --- | --- | --- |
| A: repainted body texture | Cloth, gloves, boots, whole outfits | No extra triangles |
| B: small rigid pieces fixed to a bone | Helmets, hats, shoulder plates, short capes | Each: 1,200 triangles, one 512 px texture, one material. Worn together: 4 pieces, 4,800 triangles (D195; 3 and 3,500 before) |
| C: fitted pieces that bend with the body (**Built**, D214, D215) | Chests with a skirt and shoulder plates, and gloves (a pair counts as one piece) | Each: 1,200 triangles, one 512 px texture, his own 24 bones; inside the same 4 pieces and 4,800 triangles |

**The first fitted set** is the Guardian's Tier 1, Driftwood, which Lior approved on stills in both cameras:

![Driftwood Cap and Driftwood Guard from five sides and from the isometric camera: before, after, and after with a cape.](img/fitted-gear.jpg)

- **Helmet:** boat planks under an iron keel that rises to a small prow, an iron brow band with a bronze boss, cheek guards, and a neck guard of two short boards. The face, the fringe and the hair at the back stay in view, from above too.
- **Chest:** three lapping boards, thick in front and thin behind so that the scarf's tails lie over them; a strap, a belt with a buckle, six skirt plates with gaps to run in, and two broad shoulder plates.
- **How it is made:** `tools/gear_art/fitted.py` lays each point a chosen way outside the coat and gives it the coat's own bones there. Run it again after any change to the coat or the hair. The front stays stiff; the thin sides and back follow the coat, so no cloth comes through when an arm goes up.
- **Rules:** paint stays under a fitted piece in the same colours; the ink line is thinner where boards lap; a second mesh without shoulder plates is worn under a cape.
- **Putting gear on never stops the game:** what he carries is read ahead on a thread as it enters the bag, so a set goes on in 1 to 2 ms (about 20 before).

**Every set follows its icons** (D215), built from the same parts, with its own colours:

![All eight sets from five sides and from the isometric camera.](img/gear-sets.jpg)

| Set | Helmet | Chest | Gloves |
| --- | --- | --- | --- |
| Guardian Tier 1, Driftwood | Boat planks and iron | Boards, strap, broad plates | Iron-banded bracers |
| Guardian Tier 2, Cedar | Red lacquer, gold horns round a stone | Red boards with gold rims, a stone, wider plates | Red and gold |
| Guardian Tier 3, Shrine-Iron | Navy, two pairs of gold horns, a red stone | Navy, mended with gold; a horn on each shoulder | Gold, with a crown of points |
| Sea-Gate Bulwark (rare) | – | Sea blue and ice, a wave on each skirt plate, leaves and horns on the shoulders | – |
| Duelist Tier 1, Driftwood | Tied blue headband with a leather patch | Crossed collar, corded sash, cloth flaps | Cloth wraps |
| Duelist Tier 2, Cedar | Silver wings round a teal stone | The same in blue and silver, one shoulder plate | Wraps with a stone |
| Duelist Tier 3, Shrine-Iron | Gold wings and two ice leaves | Navy, teal and gold, mended; two horned plates | Navy and gold |
| Tidewalker Haori (rare) | – | White and ice, one broad and one small shoulder plate | – |

- **The face stays in view:** the icons' face masks are left out, as in the approved helmet.
- **One mesh:** what he wears is sewn into one mesh with one 1,024 px picture on a thread, so a full set costs one draw. He keeps his old gear for the few frames it takes.

**In the game:** the painted cloth and boots are packs 40a and 40b; Tier 3's are Tier 2's drawing in Shrine-Iron's colours (`tools/gear_art/tier3_paint.py`). The hats, capes, Dusk Outfit, Shrine-Keeper's Coat and weapon skin are placeholders made by script (`tools/gear_art/`).

**Proposal** for the look: Tier 1 is plain leather and iron. Tier 2 is lacquered cedar with class colours, oxblood and bronze for the Guardian, coastal blue and silver for the Duelist. Tier 3 is dark iron with Kintsugi gold.

## Weapons on the hero

**Built** (D182). Astra's pack 39, 320 to 1,152 triangles and one 512 px texture each:

| | Guardian's pike | Guardian's kite | Duelist's pair | Rarity |
| --- | --- | --- | --- | --- |
| Tier 1 | Weathered: ash and plain steel | Weathered | Plain | Blank |
| Tier 2 | Dawnbell: bronze wings, gold seam | Dawnbell: red trim, silver star | First Light: flared tips, gilt line | Verdant |
| Rare | Tidecrest: sea-steel tines, blue point | – | Frostleaf: ice-blue leaves | Amber |
| Tier 3 | Shrine-Iron: gate-shaped head, gilded split blade | Shrine-Iron | Shrine-Iron: notched choppers, broken gold | Verdant |
| Tier 4 trial | Stormfork: indigo and lemon-gold lightning | – | Cinder (right, fire) & Gale (left, wind) | Amber |

- A look never changes reach: hits are measured on the first pike and sword.
- Each weapon's trail has its own colour. Tier 1 keeps the class's.
- **Leaves by rarity:** Blank none, Verdant 3, Amber 6 round the body, and one or two small ones off the weapon and one off the shield. They fade in front of the face, and go away under an outfit or a weapon skin.
- Crisp-edged models need `tools/gear_art/outline_normals.py`, or their ink outline tears. It also thins the line where prongs are close, and leaves it off a kite's emblem. `tools/gear_art/repaint.py` changes single colours, and `icons.cjs` draws icons in pack 41's style. `tools/gear_art/fit_check.py` measures how far gear goes into the body in every move, fitted pieces too (`--fit=`).

## Rendering

| | Low | Medium |
| --- | --- | --- |
| Outline | None | Dark, 0.016 m |
| Edge smoothing | None | 2× MSAA |
| 3D scale | 75% | 100% |
| Measured on Intel UHD | 200 FPS average, 118 at the 1% low | 111, and 40 at the 1% low |

- Two to three light bands, a soft rim light, blob shadows, one warm light from the upper left, violet-tinted shade. The hero's skin and hair have their own shade, see "The Ward's model".
- Every blob shadow is drawn in one call, however many actors there are: give an actor a `GroundShadow` node, never a mesh of its own. **Built** (D199).
- Whatever a fight shows for the first time (a monster kind, an effect, a letter size) is drawn once behind the loading card, or it freezes the frame it first appears in. New effects go into `Fx.warm()` or `Hero.warm_effects()`, new HUD text into `HudKit.FIGHT_TEXT`. **Built** (D199).
- Floors stay clean and low-noise so bodies and warnings read.

### The Dusk Coast's light and paint

**Built** (D231). Nothing on the island is lit while the game runs: light is painted in beforehand, so it costs nothing per lamp or shadow.

| Part | Colours |
| --- | --- |
| Horizon to zenith | `#FBA68B`, `#C985A3`, `#655C9E`, `#262F6B` |
| Sand, road | `#D6B296`, `#E0BB9A` |
| Meadow, forest, plateau grass | `#8B9960`, `#5B7C5D`, `#A79A65` |
| Slate, moss | `#837C8F`, `#6E746A` |
| Sea, shore to deep | `#66B8B0`, `#307A96`, `#26497C` |
| Shade over any of these | `#8582B5` |

- **One sun.** `region1/air.gdshaderinc` holds the light's direction, the sky's colours and the haze for the sky, the ground, the scenery and the lamps. Characters on the island take the same direction.
- **Everything touches the ground.** Contact shadows under each piece, soft shadows that blur with height, and warm pools under lamps.
- **Amber belongs to lamps**, so a lit lantern is always the warmest thing in view.
- **Shapes** (**Built**, D232): one clear outline first, soft bends and few hard edges. Pines are low clouds of needles with a ragged hem, dark beneath. Stones are cut, not lumpy. Columns and blocks have worn, lighter edges.
- **Materials** (**Built**, D232): 64 painted tiles on one 2048 px sheet, `tools/coast/island/tiles.py`. Wood and stone tiles have a lighter rim, which paints the edge of every board and block.
- **Stonework** (**Built**, D233): paving in big stones of a few sizes with worn, lighter edges, mostly one warm grey so fights stay readable; treads paler where people walk; sea walls in courses that darken toward the water.
- **The map** (**Built**, D234) follows the island: after a change to the island, run `python tools/coast/island/chart.py`.
- To change the island, edit `tools/coast/island/` and run `python tools/coast/island/build.py` (20 s), then `tools/godot.ps1 --headless -s tools/coast/island/pack.gd` (5 s). `tools/coast/views.gd` photographs 18 spots in both cameras.

## Budgets

| Limit | Value |
| --- | --- |
| Whole scene on Low | Under 150 draw calls and 150,000 triangles |
| Enemies at once | 12 |
| Hero / cultist / boss | 12,000 / 8,000 / 12,000 triangles |
| Companion or NPC / prop | 10,000 / 2,500 triangles |
| Each character | One mesh, one material, one 1024 px texture, 24 bones |

Check `docs/PERF_BUDGET.md` before adding a model. Any Meshy or Nano Banana spend needs Lior's approval first.

## Planned interface and effect changes (agreed Dec 24)

| What | Change | State |
| --- | --- | --- |
| Monster book | A page per monster at Old Haru's, filled as you witness its moves ([chapter 2](02-world-and-map.md)) | Planned |
