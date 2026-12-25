# Sunshower

A first playable sketch of a new game: a bright chibi world made of umbrellas, and a Duelist who fights with two
living ones. It is a Godot 4.8 project of its own. It shares no files with the current game or with Hakuyō Reborn, and
both still start as before.

**Play:** `run_sunshower.bat` in the folder above. The first start prepares the pictures and models, about a minute.

## The idea

**Folded, an umbrella is a blade. Open, it is a roof.** Every move opens or folds one.

- **Sun** (red, left hand) keeps things off and brings the light.
- **Rain** (blue, right hand) cuts with water and leaves foes soaked.
- Sunlight on a soaked foe bursts into a **rainbow** that hits everyone near.
- Wherever an umbrella opens, the meadow comes into flower.

One storm is three waves of umbrella spirits, then Gorogoro, the thundercloud with the drum. Between two waves three
paper charms float down. Walking into one keeps it for this storm and calls the next wave, so the player sets the pace.
There are three storms, then they come round again darker, quicker and stronger. How far he has come is kept in
`user://sunshower.json`.

**Colours mean one thing each.** Blue soaks, red bursts what is soaked, pale is a plain cut, and pink on the ground is
where it is about to hurt.

The first start begins with a lesson of six steps. Enter skips it; "Practice" on the title brings it back.

## Keys

| Key | What it does |
|---|---|
| W A S D, mouse | Move and look. Tab or the wheel button holds the view on one foe |
| Left button | Cut, five in a row (hold it). The fifth opens Sun: a red finish. In the air: dive, also red |
| Right button, held | Sun opens and keeps blows off. Opened at the last moment: POP, the blow goes back |
| Right button, let go | The rain Sun caught flies as a blade of water (up to 3 drops). F or Ctrl do the same as the right button |
| E | Throw Rain: it hangs in the air and spins. Jump on it. E again calls it back |
| Q | Spin with both open: soaks everyone round you and ends in sunlight |
| Space | Jump, jump again, hold to glide. Every umbrella roof throws you up |
| Shift | Dash. Through a blow at the last moment, time slows |
| R | Sunshower, when its ring is full |
| Esc | Pause, keys, settings |

Three isles float beyond the edge. On each an umbrella is asleep: the silver dome, the pike and the lantern staff.
Waking one gives a heart for good. They are the weapons that come next; in this sketch they cannot be fought with yet.

## Where things are

| File | What it is |
|---|---|
| `scripts/actors/umbrella.gd`, `shaders/canopy.gdshaderinc` | Every umbrella: one shape that folds by a number. A new weapon starts as a line in `KINDS` |
| `scripts/actors/hero.gd` | The Duelist: what each key does, guard, throw, glide, what hits whom |
| `scripts/actors/moves.gd` | His moves as key poses, and the paint his edges leave (below) |
| `scripts/actors/puppet.gd` | Puts a pose on the skeleton: hips, back, arms that reach the grip, feet that stay planted |
| `shaders/trail.gdshader` | The paint: a ribbed, scalloped slice of umbrella paper |
| `scripts/actors/foe.gd`, `boss.gd` | The spirits and the drummer |
| `scripts/world/world.gd` | The island, the isles, flowers and weather, made in code when the game starts |
| `scripts/core/game.gd` | The storm: lesson, waves (`STORMS`), charms (`CHARMS`), boss, winning and losing |
| `scripts/ui/hud.gd` | Everything on the glass and the menus |
| `scripts/core/check.gd` | The game checks itself (below) |

## How a move is made

No attack is a recorded clip. A move in `Moves.R` is a few key poses, each with its time: how the body turns, tilts and
crouches, and for each hand where the fist is, where the umbrella points and how far it is open. Curves join them.
`Puppet` turns that into bones: the hips lead, the back follows, the arms bend to reach, the feet step and then stay
where they stand. Going from one move to the next never jumps, because the difference dies away.

The paint in the air is made from the same poses: it is the path the steel really took, so it always sits on the edge.
Past the tip it curls over like the roof of an umbrella.

To change a move, change its rows and look: `--shots=moves --moves=cut1,cut5 --eye=play --every=0.033 --foe` puts every
frame on one sheet (`--eye` also takes `near`, `side`, `front` and `high`, `--round=60` walks round him). `--film=moves`
plays them all, slowly first.

The umbrellas' own sounds are made by `tools/make_sounds.py`.

## Where the rest comes from

The hero's body, his running legs and his fall, the trees, stones, other sounds and music come from Hakuyō Reborn. Gorogoro's body was made with
Meshy; his drum and mallets, the spirits, umbrellas and houses are made in code.

## Checks

Options go after `--`, for example `run_sunshower.bat -- --check`.

| Option | What it does |
|---|---|
| `--check=rules` | Each move against what it promises |
| `--check=keys` | The same through real key presses and mouse clicks, from the title and the lesson on |
| `--check=people` | Four kinds of player play a storm: `--who=masher,both,new,good`, `--ease=gentle`. Shows what hit them |
| `--check` | A simple pilot plays a whole storm (`--storm=3` for a later one). `--check=idle` stands still and must lose |
| `--check=stalls` | The drummer on a machine that chokes: pauses of up to two seconds thrown in |
| `--bench` | Frame rate in the meadow, in a wave and against the drummer |
| `--shots=title,play,boss --out=<folder>` | Pictures of set scenes; `--shots=moves` puts his moves on sheets (above) |
