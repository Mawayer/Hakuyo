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

![The Guardian with Astra's Kite Shield, which isn't in the game yet. Large head, small body, mitten-simple hands, clear weapon.](img/guardian.jpg)

- Large head, short limbs, simple hands. The silhouette must read at about 118 pixels tall.
- Weapons are slightly oversized so an attack reads from the camera.
- Danger comes from posture and proportion, not detail. Bosses are stretched; cultists are small, bell-shaped and slightly silly.

| Character | Height | | Object | Size |
| --- | --- | --- | --- | --- |
| Hero | 1.20 m | | Pike | 1.10 m |
| Cultist | 1.15 m | | Duelist's blades | 0.496 m |
| Elite | 1.38 m | | Kite Shield (Astra's) | 0.46 m |
| Bell Warden | 2.40 m | | Shield in the game today | 0.36 m, round |
| Shiori | 1.18 m | | Floor grid | 1 m |
| Breaker Crab | 0.72 m | | | |

## Character colours

| Character | Palette |
| --- | --- |
| The Ward | Silver hair, amber eyes, **crimson scarf**, ivory surcoat, indigo and tan |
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
| Lane | Sea-Gate Lunge |
| Ring | Crimson Bell Slam, Echoing Toll |

A violet fill grows to a bright edge and flashes at the strike. The shape matches the real hit area, measured from the animation. High-contrast telegraphs are a Decided accessibility option.

## Effects

- **Quiet until contact.** Light effects while moving, a clear burst at the hit, then gone.
- **Guardian:** weight. Stone seams, shock rings, warm gold, a shield crest.
- **Duelist:** edges. Thin arcs, crystal shards, icy light.
- **Trails follow the real blade,** never a generic arc.
- **Warnings stay on top.** An effect may never hide a telegraph.
- A cultist dissolves into violet motes.
- Effects should get brighter as the weapon grows; see [chapter 5](05-progression.md).
- Astra's limits per skill: 4 draw calls and 4,000 triangles.

Astra's fuller skill effects (pack 20) are approved as a direction but not in the game.

## Interface

### On screen during play

| Element | Colour or size | Status |
| --- | --- | --- |
| HP bar | `#E6384D` | Built |
| Guard meter, thin bar under HP | `#8CBFFA`; broken `#D9994D` with a 30% mark | Built |
| Cultist / boss HP | `#9E42F2` / `#C22957` | Built |
| Combo counter | 64 pt | Built |
| Skill bar: icon, key, cooldown sweep | 72 px tiles, bottom centre | Merging (D144) |
| Combo prompt | 64 px tile, 48 px for R | Merging (D141) |
| Shiori's frame | Jade | Built |
| Boss name | 24 pt, lost letters blank | Built |
| Burn badge | Seconds left, beside the HP bar | Built |
| Slow and stun icons, potion timer | One timer, two icons | Decided |

Bars are a `#3D2B45` track inside a `#1F1224` frame at 85%.

### Skill icons

**Merging** (D144). Astra pack 37: 14 icons at 256 px, shown in [chapter 3](03-classes-and-skills.md). The Guardian and the Duelist have a skill bar at the bottom of the screen with each skill's icon and key. A cooling skill is dimmed under a clockwise sweep with the seconds; a skill that can't be used now is dimmed; Shield Bash gets a gold edge while a block can be answered. Quickening's tile says "soon" until the skill exists. The Wanderer has no bar.

| | Ground | Frame |
| --- | --- | --- |
| Guardian | Oxblood | Bronze corners with rivets |
| Duelist | Coastal blue | Steel, paired corner cuts |
| Shared | Olive | Small diamond corners |

Plain steel and leather with no glow, because bright colour is saved for upgrades. Bold dark outlines, flat shading, one clear action each. They must read at 48 px, and in grey while cooling down. Keep key labels out of the art, because keys can be remapped.

### Combo prompts

**Merging** (D141). Neon's plan (`Deliverables/design/combo-prompts/plan.md`). When a chain opens, a tile pops up near the hero with the skill's icon, its key and a draining bar.

| Chain | Window |
| --- | --- |
| Third basic hit → Q | 0.8 s |
| E → Q | 0.8 s |
| Blocked hit → Shield Bash | 3.0 s |
| Shield Bash → Q | 0.8 s |
| R, as a smaller second tile marked "½ CD" | 0.8 s, only while Q is cooling down and R is ready |

Leaping Slash → E is left out for now.

- If the skill is cooling down, the tile shows grey with the seconds left, and lights up if it becomes ready in time.
- One main tile of 64 px, and 48 px for R. Edges: gold `#FFD65A` for the Guardian, ice `#DCF8FF` for the Duelist, bright gold `#FFE066` for Shield Bash.
- Over the shoulder it sits right of the crosshair; in the isometric view it follows the hero.
- **F3 → Combo prompts** moves it over the skill bar or turns it off; the choice is remembered.
- It is hidden while the hero is hurt, guard-broken or dead, and while the F1, F3 or T panel is open.

### Skill window (K)

**Decided, not built** (Lior, Dec 22). TERA-style.

| Part | Rule |
| --- | --- |
| Opens with | `K` |
| Shows | Every skill of your class, always, so you see what's coming |
| Unlocked skill | Full-colour icon |
| Locked skill | Greyed out, with what unlocks it: a level or a quest |
| When you earn it | It lights up |
| Layout | A plain list or grid. **No complex tree** |
| Later | A light glyph-style layer: small tweaks per skill, such as a shorter cooldown or an extra hit |

**Proposal** for the details: reuse the skill-bar icons; let each entry show its key, cooldown, cost and one plain sentence; leave room beside each skill for the later tweaks.

### Other screens, all Decided and not built

Quest log and Leaf archive (both styled like Haru's ledger), dialogue box, equipment with compare, merchant, painted island map, and settings with remapping, text at 100 / 125 / 150% and high-contrast telegraphs.

## Rendering

| | Low | Medium |
| --- | --- | --- |
| Outline | None | Dark, 0.016 m |
| Edge smoothing | None | 2× MSAA |
| 3D scale | 75% | 100% |
| Measured on Intel UHD | 200 FPS average, 118 at the 1% low | 111, and 40 at the 1% low |

- Two to three light bands, a soft rim light, blob shadows, one warm light from the upper left, violet-tinted shade.
- Floors stay clean and low-noise so bodies and warnings read.

## Budgets

| Limit | Value |
| --- | --- |
| Whole scene on Low | Under 150 draw calls and 150,000 triangles |
| Enemies at once | 12 |
| Hero / cultist / boss | 12,000 / 8,000 / 12,000 triangles |
| Companion or NPC / prop | 10,000 / 2,500 triangles |
| Each character | One mesh, one material, one 1024 px texture, 24 bones |

Check `docs/PERF_BUDGET.md` before adding a model. Any Meshy or Nano Banana spend needs Lior's approval first.
