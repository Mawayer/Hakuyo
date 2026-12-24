# 11. Audio

## Where it stands

| | |
| --- | --- |
| Sound effects | **Built.** 62 synthesized sounds, seven of them the story's, played with random variations (D139). Six more **Merging** (D203), and four for the Warden (D205) |
| Footsteps | Built, for the hero |
| Voice acting | None, by design. Text blips are Decided, not built |
| Music | Three of ten tracks, **Merging** (D220). See "Music" below |
| Listening check | As of the last team note (Dec 22), nobody had listened to the new sounds in the game, nor to the music in it |

## Sound identity

Each fighter owns a material. You should know who struck with your eyes closed.

| Who | Sounds like |
| --- | --- |
| **Guardian** | Wood and warm metal: ringing iron, a horn and taiko for the Roar |
| **Duelist** | Razor air and small crystal chimes |
| **Bell Warden** | A bronze temple bell. **Reserved for him** |
| **Cultists** | Ritual wind: a drawn breath before the strike, a soft release at death |
| **Shiori** | A glass wind chime |
| **Weapon awakening** | Molten gold and a warm shrine tone |

The Breaker Crab snaps its pincers when it strikes.

**Every kind winds up with a sound of its own** (**Merging**, D203), loudest as the blow comes, so you know who is about to strike without seeing him:

| Kind | Winds up with |
| --- | --- |
| Cultist | His drawn breath, as before |
| Caster | A glassy hum that climbs and trembles. The bolt leaves with a short falling cry |
| Summoner | Dry iron rattled quicker and quicker. No ring: a bell's ring stays the Warden's |
| Bound Shade | A hollow breath drawn in |
| Tide Elite | A deep growl |
| Breaker Crab | Claws clacking quicker and quicker |

**The Warden's blows** (**Merging**, D205). They shared one sound, and he wound up with a cultist's breath.

| Blow | Sounds like |
| --- | --- |
| Any, winding up | His bell as if heard backward, loudest as the blow lands |
| Claw Sweep | A short tear, as before |
| Twin Toll Reap | Two wide strokes that each ring, the second lower and heavier |
| Sea-Gate Lunge | A rush of air that ends in a crash |
| Crimson Bell Slam, Echoing Toll | As before |

They are made by `tools/make_story_sounds.py`. They were levelled by measurement; nobody has listened to them in the game yet.

**The toll outdoors** (D188): the Warden's bronze from far away, then the sea drawing back. Sachi's small bells are dry and brassy, so they can't be taken for his bronze or Shiori's glass. No sound at all belongs to the last whisper.

## Rules

- The hit is the loudest part of an attack. Swings sit under it.
- Repeated sounds need variations. The rapid cuts of Crystal Flurry stay quiet.
- A warning sound must survive a crowded fight.
- Footsteps are felt more than heard.
- Keep 1.2 to 4.2 kHz clear in music, where hits and warnings live.

## Mix

| | Value |
| --- | --- |
| Master / effects / music | 0 / −4 / −6 dB |
| Sounds at once | 14 |
| Random pitch | ±8% |
| File format | WAV, mono, 44.1 kHz. Not OGG: starting one takes half a millisecond, and a hit starts three (D199) |
| Trims | Footsteps −15, Flurry cuts −7, enemy wind-up −6, Dash −5, swings −4 dB |

"Voices" in the `F3` panel covers the hero's hurt and death and the monsters' wind-up and death sounds. It is on by default.

## Music

**Merging** (D220). One track plays at a time. It follows the place he is in, and a fight and the Bell Warden come before that. Three of the ten tracks exist, all from Lior's takes of Dec 23. Until the others do, the next best one plays, so no part of the coast or the cave is silent by accident.

| Track | Plays | State |
| --- | --- | --- |
| `dusk_coast` | The whole coast | **Merging.** 1:29, 86 BPM |
| `tide_cave` | Tide Cave | **Merging.** 1:40, 86 BPM |
| `boss_warden_p1` | The Warden's fight | **Merging.** 1:20, 132 BPM |
| `boss_warden_p2` | The Warden, once the weapon wakes | Missing. The first track goes on |
| `overland_combat` | Any fight with a pack | Missing. The place's music goes on |
| `village` | Haru's Landing | Missing: the coast's |
| `pine_shrine` | Pine Shore Shrine | Missing: the coast's |
| `shiori_theme` | Talking with Shiori, the cave's shrine, after the Warden | Missing: the coast's or the cave's |
| `shipwreck` | The beach, in the first quest | If credits are left: the coast's |
| `cave_combat` | Fights in the cave | If credits are left |

**How it changes**

- A new place is followed after 1 s, with a fade of 2 s. Its music goes on from where it was left.
- A fight's track comes in on the beat in 0.4 s, and ends 4 s after the last blow. A swing at the air is no fight.
- It drops 6 dB under a talk and the pause card, and 12 dB under the Warden's toll and after a death.
- **Silence is kept for four moments:** the crossing, up to the look out to sea; the Warden on his knees; the seconds after he lets go; and the scene on the landing after the letter, until the title.
- The settings page has a **Music** slider from 0 to 100%. The game remembers it.

**How it sits under the sounds.** Measured, not yet listened to: every warning and hit stands at least 3 dB over the loudest moments of the music in its own pitch, and 8 dB or more over the usual ones, apart from footsteps. The closest is the Warden's wind-up, so his music plays 2 dB lower.

**To add a track:** make it with the prompt in `Deliverables/audio/01-sound-pass/MUSIC_PLAN.md`, then cut, encode and name it as that plan says. Nothing in the code changes.

Astra's earlier sound previews (packs 25 and 26) aren't used.
