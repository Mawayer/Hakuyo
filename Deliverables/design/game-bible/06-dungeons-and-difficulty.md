# 6. Dungeons and difficulty

Three dungeons, one at the end of each area. Only Tide Cave is designed. All seven of its rooms are playable from the story, on Easy and Hard (**Built**, D216). In `main` only the last one is (**Built**, D188).

## Entering

- Talk to Shiori at the Sea-Gate landing and choose Easy or Hard. There are no walk-in portals.
- Recommended level 4. From level 3 you may enter with a warning.
- Re-enter as often as you like, with no cooldown.
- Leaving puts you back beside Shiori.

## Easy, Medium and Hard

**Built** (Medium is D225). For Tide Cave only. Dungeons 2 and 3 are decided after playtesting it (D131).

| | Easy | Medium | Hard |
| --- | --- | --- | --- |
| Unlocks | Quest 4 | After one Easy clear | After one Easy clear |
| Shiori calls it | "Take me in." | The amber lantern | The red lantern |
| Monster and boss HP | 1.0× | 1.3× | 1.6× |
| Monster and boss damage | 1.0× | 1.17× | 1.35× |
| Kill EXP | 1.0× | 1.25× | 1.5× |
| Monster level, for the EXP cut (D175, D224) | 4 | 4 | 4 |
| Boss coins, every clear | 120 | 150 | 180 |
| First clear bonus | 975 EXP + 385 story EXP | 50 coins | 100 coins |
| Rare weapon in the chest: chance, more per miss, certain within | 8%, 4%, 10 clears | 14%, 7%, 7 clears | 20%, 10%, 5 clears |
| Rare armor in the chest | 10%, 5%, 8 clears | 17%, 8.5%, 6 clears | 25%, 12.5%, 4 clears |

Repeat clears pay kill EXP and a small chest with the boss coins and the rare weapon and armor rolls; the first clear's chest is bigger. The odds are shown on the chest (D143). See [chapter 5](05-progression.md). Warning times, attack shapes and Shiori's healing are the same on all three. A miss counts for the next clear whichever difficulty it was.

The open world has no difficulty setting.

### What the difficulty reaches

**Built** (D224). Its HP and damage count for everything in the cave: the packs, the Bound Shades a summoner calls, and the Warden, also if he stands up again. His F3 damage readout includes them.

## Tide Cave

Seven flooded rooms, aimed at 18 to 21 minutes the first time and 15 to 17 when you know them (**Built**, D229). An automatic player at level 4 in his first gear, which attacks 45% of the time and keeps clear the rest to stand in for a person, needed 17 minutes on average with either class, over three runs each: 16.8 to 17.4 as the Duelist, who never died, and 14.0 to 22.0 as the Guardian, who died up to twice. It doesn't read, explore or open its bag, so the length of a first visit is an estimate. One that never lets up needs 8 to 9 minutes; before D229 it needed under 4.

![Five of the rooms in the game: the landing, the causeway and the nave over the shoulder; the shrine in both cameras, and the Sea-Gate behind it.](img/cave-rooms.jpg)

| Room | Size (m) | Enemies, pack after pack | What it teaches |
| --- | --- | --- | --- |
| 1 Sea-Mouth Landing | 18 × 22 | 3M; 2M 1C; 3M 1C; 2M 2C | Shiori's healing |
| 2 Outer Floodgate | 18 × 18 | 2M 2C; 3M 1C; 1E 1M 2C; 3M 1C | Two attackers at once. **First stirring** |
| 3 Drowned Causeway | 16 × 24 | 3M 1B; 2M 2B; 1E 2M 1B; 3M 2B | Burn, Shiori's cleanse, and the water |
| 4 Lantern Cistern | 20 × 20 | 3M 1B; 2M 1U 1B; 1E 2M 1B; 2M 1U 2B | Rush the summoner |
| 5 Bell-Keeper's Nave | 20 × 20 | 1E 2M 1B 1U; 3M 1B; 2M 2B; 2E 1M 1B | Everything together, up to 7 enemies |
| 6 Tide Cave Shrine | 8 × 8 | Safe | Checkpoint. **Second stirring** |
| 7 Sea-Gate | 16 × 16 | Bell Warden | The boss |

M cultist, C caster, B cinder caster, U summoner, E elite. A summoner adds up to 2 Bound Shades. One enemy may attack at a time in room 1, two in rooms 2 to 5.

**How a room goes** (**Built**, D216):

- **The way on is closed by violet chains** until everyone in the room has fallen. Then they sink, and the next room wakes.
- **Packs stand where Astra's markers are** and turn when you step into their room. A second pack with markers of its own minds its own business until the first has fallen.
- **The later packs come in** (D229): 6 seconds after the last enemy fell the sea draws back, and the next pack stands where the first ones stood. That is the moment to drink and to let the skills return. In room 4 every pack after the first comes in this way.
- **The cave's enemies last longer and hit softer** than those outside at their level: 1.9 times the HP, about 0.7 times the damage. So a room is longer without being deadlier. The Warden is as he was.
- **Shiori comes along** and says a line in each room, once.
- **The room 6 shrine** fills HP the first time you reach it, and brings you back there from then on.
- **The Warden stands at his rope** and doesn't look round. When you step onto his floor, chains close the way back and he turns.
- **Leave** at the landing whenever nothing holds you: `F` **Go back out**.

**If you die,** you wake at the entry or, once reached, at the room 6 shrine. Cleared rooms stay cleared, also after a break or after leaving. A new run starts once the Warden has fallen, or when you choose the other difficulty.

**What each room tells** (**Built**, D217):

- **Room 2, the first stirring.** When the room falls, a gold seam opens in the weapon and the first letters of its name rise from it.
- **Room 3, the flood.** Every 14 s, and first after 6, a bell tolls and the sea covers 3 m along both side walls for 3 s. It does no harm. It puts out a burning hero, a second way besides Shiori's cleanse. Her line: *"He used to ring it so softly you had to stop walking."*
- **Room 4, one lamp.** Every paper lamp in the room is out except one on the west side. When the room falls she says: *"A lamp for every boat that's out."* *"That one was lit before you were born. He won't let me near it."*
- **Room 5, the kneeling walkers.** They kneel toward the bell with their backs to you and don't look round. Come within 7 m of one and the bell tolls: they bow to the floor for 3 s, then all of them turn on you. Hit one first and they turn at once. Either way the first blow is yours.
- **Room 6, the three hooks.** `F` **Look at the three hooks**: a bell-rope's end, a jade leaf, and a snag of crimson thread. Shiori stands beside them and tells of them in one framed shot. She gives you the leaf, **the Bookmark**, and the weapon stirs a second time: half its name.

![The low path under water, the kneeling walkers, one lamp among those that are out, and Shiori at the three hooks.](img/cave-tales.jpg)

### The end of the fight

**Built** (D186).

1. At 45% HP the weapon awakens, its name burns in, and phase 2 begins. Only the first clear wakes it (D224).
2. At zero he doesn't fall. The first time, he kneels and keeps reaching for the rope. He can't be hit, and he waits as long as you do.
3. `F` **Tell him.** *"Boat's in."* He lets go, and one white leaf rises.
4. Shiori says her farewell. The chest comes up on the rope.
5. Behind the torii is the first Leaf, the aunt's letter. The note from the boat fills in its two blanks.
6. Outside, the sea is flat and Issei's bell isn't answered. A white whisper says your name.

Later clears fight the cave's memory of him: he doesn't kneel and says nothing, and his bar reads THE BELL WARDEN.

**If he beats you,** the screen says how far he fell, your best from the second loss on, and one tip for the attack that killed you and your class.

### Clear times

| Easy, level 4, first gear | Guardian | Duelist |
| --- | --- | --- |
| At a person's pace, three runs | 14.0, 15.3 (1 death), 22.0 (2 deaths) min | 16.8, 16.9, 17.4 min, no deaths |
| Without a pause, one run | 7.9 min, no deaths | 9.0 min, no deaths |

Played by the automatic player of `tools/cave_run.gd` (D229). In the Warden's room the slower one can't die, so his fight is timed without starting over. Medium and Hard haven't been timed.

## Dungeons 2 and 3

| | Sunken Temple | Blank Sanctum |
| --- | --- | --- |
| Recommended level | 7 | 9 |
| Boss | Lantern Abbot, 8,000 HP | Many-Masked, 11,000 HP |
| Companion | None | None |
| First clear | 1,300 EXP, 220 coins, Dusk Outfit | 1,550 EXP, 400 coins, Seam Weapon Skin |
| Known idea | Braziers as a set piece | The boss steals your weapon for a while |
| Rooms | Not designed | Not designed |
