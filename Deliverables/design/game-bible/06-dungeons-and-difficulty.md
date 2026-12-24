# 6. Dungeons and difficulty

Three dungeons, one at the end of each area. Only Tide Cave is designed. All seven of its rooms are playable from the story, on Easy and Hard (**Built**, D216). In `main` only the last one is (**Built**, D188).

## Entering

- Talk to Shiori at the Sea-Gate landing and choose Easy or Hard. There are no walk-in portals.
- Recommended level 4. From level 3 you may enter with a warning.
- Re-enter as often as you like, with no cooldown.
- Leaving puts you back beside Shiori.

## Easy and Hard

For Tide Cave only. Dungeons 2 and 3 are decided after playtesting it (D131).

| | Easy | Hard |
| --- | --- | --- |
| Unlocks | Quest 4 | After one Easy clear |
| Monster and boss HP | 1.0× | 1.6× |
| Monster and boss damage | 1.0× | 1.35× |
| Kill EXP | 1.0× | 1.5× |
| Monster level, for the EXP cut (D175) | 2 | 4 |
| Boss coins, every clear | 120 | 180 |
| First clear bonus | 975 EXP + 385 story EXP | 100 coins |

Repeat clears pay kill EXP and a small chest with the boss coins and the rare weapon and armor rolls; the first clear's chest is bigger. The odds are shown on the chest (D143). See [chapter 5](05-progression.md). Warning times, attack shapes and Shiori's healing are the same on Hard.

The open world has no difficulty setting.

### Planned difficulty (agreed Dec 24)

**Planned.** Three difficulties: **Easy, Medium and Hard**. Medium sits between the other two. Its multipliers, rewards and how it unlocks are to be tuned. The Bell Warden goes from 2,900 to 4,200 HP on Easy, and Hard stays 1.6 times Easy (6,720).

### Known issues on Hard and repeat clears

- The code that builds Tide Cave's trash packs doesn't apply Hard's HP and damage multipliers. Rooms 1 to 6 aren't playable yet, so no player meets it today.
- On a repeat clear the Warden's phase 2 still wakes the weapon for +15%, on top of the woken or rare weapon already carried.
- The boss's respawn sets his HP without Hard's 1.6×.

## Tide Cave

Seven flooded rooms. The aim is 18 to 21 minutes the first time and about 16 when you know it. **As built it is much shorter.** An automatic player at level 4 with Tier 1 gear walked and fought through it in 3.4 minutes as the Guardian and 3.8 as the Duelist, without dying. A person looks around, reads and makes mistakes, so expect two or three times that, still far from the aim. The aim counted 13 minutes of walking, and the path is 160 m. Whether to keep the cave short or add packs waits for Lior ([chapter 13](13-open-questions.md)).

![Five of the rooms in the game: the landing, the causeway and the nave over the shoulder; the shrine in both cameras, and the Sea-Gate behind it.](img/cave-rooms.jpg)

| Room | Size (m) | Enemies | What it teaches |
| --- | --- | --- | --- |
| 1 Sea-Mouth Landing | 18 × 22 | 3M; then 2M 1C | Shiori's healing |
| 2 Outer Floodgate | 18 × 18 | 2M 2C | Two attackers at once. **First stirring** |
| 3 Drowned Causeway | 16 × 24 | 3M 1B; then 2M 2B | Burn, Shiori's cleanse, and the water |
| 4 Lantern Cistern | 20 × 20 | 3M 1B; then 2M 1U 1B | Rush the summoner |
| 5 Bell-Keeper's Nave | 20 × 20 | 1E 2M 1B 1U | Everything together, up to 7 enemies |
| 6 Tide Cave Shrine | 8 × 8 | Safe | Checkpoint. **Second stirring** |
| 7 Sea-Gate | 16 × 16 | Bell Warden | The boss |

M cultist, C caster, B cinder caster, U summoner, E elite. A summoner adds up to 2 Bound Shades. One enemy may attack at a time in room 1, two in rooms 2 to 5.

**How a room goes** (**Built**, D216):

- **The way on is closed by violet chains** until everyone in the room has fallen. Then they sink, and the next room wakes.
- **Packs stand where Astra's markers are** and turn when you step into their room. A second pack minds its own business until the first has fallen. In room 4 it isn't there yet: it comes in when the first falls.
- **Shiori comes along** and says a line in each room, once.
- **The room 6 shrine** fills HP and MP the first time you reach it, and brings you back there from then on.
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

1. At 45% HP the weapon awakens, its name burns in, and phase 2 begins.
2. At zero he doesn't fall. The first time, he kneels and keeps reaching for the rope. He can't be hit, and he waits as long as you do.
3. `F` **Tell him.** *"Boat's in."* He lets go, and one white leaf rises.
4. Shiori says her farewell. The chest comes up on the rope.
5. Behind the torii is the first Leaf, the aunt's letter. The note from the boat fills in its two blanks.
6. Outside, the sea is flat and Issei's bell isn't answered. A white whisper says your name.

Later clears fight the cave's memory of him: he doesn't kneel and says nothing, and his bar reads THE BELL WARDEN.

**If he beats you,** the screen says how far he fell, your best from the second loss on, and one tip for the attack that killed you and your class.

### Expected clear times

| | Guardian | Duelist |
| --- | --- | --- |
| Easy, first / practised | 18.4 / 16.4 min | 18.2 / 16.2 min |
| Hard, first / practised | 21.6 / 19.6 min | 21.4 / 19.4 min |

These are calculated, not played, and they predate the slower Duelist (D135), D140 and growing damage (D193). The cave as built is much shorter; see Tide Cave above.

## Dungeons 2 and 3

| | Sunken Temple | Blank Sanctum |
| --- | --- | --- |
| Recommended level | 7 | 9 |
| Boss | Lantern Abbot, 3,000 HP | Many-Masked, 4,800 HP |
| Companion | None | None |
| First clear | 1,300 EXP, 220 coins, Dusk Outfit | 1,550 EXP, 400 coins, Seam Weapon Skin |
| Known idea | Braziers as a set piece | The boss steals your weapon for a while |
| Rooms | Not designed | Not designed |
