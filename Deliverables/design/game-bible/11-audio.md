# 11. Audio

## Where it stands

| | |
| --- | --- |
| Sound effects | **Built.** 62 synthesized sounds, seven of them the story's, played with random variations (D139). Six more **Merging** (D203), and four for the Warden (D205) |
| Footsteps | Built, for the hero |
| Voice acting | None, by design. Text blips are Decided, not built |
| Music | **None in the game.** Six tracks are planned with ready prompts |
| Listening check | As of the last team note (Dec 22), nobody had listened to the new sounds in the game |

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

## Music plan

**Proposal.** Nothing has been generated. Japanese instruments with dark ambience, one looping track per place, instrumental only, mastered to −16 LUFS (−14.5 for boss tracks, −17.5 for Shiori and the cave).

| Track | Tempo | Key | Loop | Character |
| --- | --- | --- | --- | --- |
| Combat arena | 118 BPM | D Hirajōshi | 1:05 | Focused, poised |
| Dusk Coast | 86 BPM | A In-sen | 1:52 | Wistful, eerie, a little warm |
| Tide Cave | 74 BPM | D In-sen | 1:44 | Submerged dread |
| Bell Warden, phase 1 | 132 BPM | D In-sen | 1:27 | Solemn and heavy |
| Bell Warden, phase 2 | 132 BPM | D In-sen | 1:27 | Tragic, golden, faster |
| Shiori | 68 BPM, 3/4 | D Hirajōshi | 1:11 | Tender |

Both boss tracks share tempo and key, so the awakening can cross from one to the other on the beat in 0.8 s.

Full prompts are in `Deliverables/audio/01-sound-pass/MUSIC_PLAN.md`. Astra's earlier sound previews (packs 25 and 26) aren't used.
