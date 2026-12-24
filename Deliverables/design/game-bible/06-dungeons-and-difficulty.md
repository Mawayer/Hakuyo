# 6. Dungeons and difficulty

Three dungeons, one at the end of each area. Only Tide Cave is designed. **Built** (D188): its last room, the Sea-Gate, is playable from the story, on Easy and Hard. Rooms 1 to 6 are not built; they exist as Astra's preview.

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

Seven flooded rooms. The aim is 18 to 21 minutes the first time and about 16 when you know it. With damage that grows (D193, **Built**) the calculation gives about 16 and 14, because the packs of rooms 1 to 6 fall faster; their sizes are set again when the rooms are built (revamp PRs 13 and 14). The Warden's own fight keeps its length.

![Astra's preview of the Bell-Keeper's Nave, room 5. A preview scene, not the game.](img/nave.jpg)

| Room | Size (m) | Enemies | What it teaches |
| --- | --- | --- | --- |
| 1 Sea-Mouth Landing | 18 × 22 | 3M; then 2M 1C | Shiori's healing |
| 2 Outer Floodgate | 18 × 18 | 2M 2C | Two attackers at once. **First stirring** |
| 3 Drowned Causeway | 16 × 24 | 3M 1B; then 2M 2B | Burn, and Shiori's cleanse |
| 4 Lantern Cistern | 20 × 20 | 3M 1B; then 2M 1U 1B | Rush the summoner |
| 5 Bell-Keeper's Nave | 20 × 20 | 1E 2M 1B 1U | Everything together, up to 7 enemies |
| 6 Tide Cave Shrine | 8 × 8 | Safe | Checkpoint. **Second stirring** |
| 7 Sea-Gate | 16 × 16 | Bell Warden | The boss |

M cultist, C caster, B cinder caster, U summoner, E elite. A summoner adds up to 2 Bound Shades. One enemy may attack at a time in room 1, two in rooms 2 to 5.

**If you die,** respawn at the entry or, once reached, at the room 6 shrine. Cleared rooms stay cleared.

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

These are calculated, not played, and they predate the slower Duelist (D135) and D140. Treat them as rough.

## Dungeons 2 and 3

| | Sunken Temple | Blank Sanctum |
| --- | --- | --- |
| Recommended level | 7 | 9 |
| Boss | Lantern Abbot, 3,000 HP | Many-Masked, 4,800 HP |
| Companion | None | None |
| First clear | 1,300 EXP, 220 coins, Dusk Outfit | 1,550 EXP, 400 coins, Seam Weapon Skin |
| Known idea | Braziers as a set piece | The boss steals your weapon for a while |
| Rooms | Not designed | Not designed |
