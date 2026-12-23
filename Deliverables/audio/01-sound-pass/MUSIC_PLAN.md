# Hakuyō music plan, v2 (Region 1 MVP)

Rewritten Dec 23, 2026. The first version is beside this file as `MUSIC_PLAN_v1.md`.
Scope: from waking on the beach to beating the Bell Warden. Music only; sound effects and ambience are separate (see "Not in the music").

## Before you press Generate

| | |
| --- | --- |
| Plan | Free: 50 credits a month, about 12 full-mix generations. Unused credits don't roll over |
| Licence | The pricing page lists "Commercial license" for Free (checked Dec 23, 2026). Save that page as a PDF into `Deliverables/audio/music/licence/` on the day you generate |
| Mode | **Full mix**, not Multi-track. Full mix sends your prompt to the model as written, and Multi-track costs more |
| Length | Set the "generate" length given for each track (or the next preset up). It is longer than the loop on purpose |
| Download | Export, **Mixdown** (WAV) |
| Looping | **The tool doesn't make real loops.** "seamless loop" in a prompt only steers the style. A later session cuts the loop |
| Credits | After the first generation, look at the counter to see what one take really costs |
| Honesty rule | Stability's terms forbid presenting output as human-made. Credit it: "Music generated with Stable Audio". A Steam release must also declare AI content |

**The budget:** 12 generations are 12 takes, not 12 finished tracks. Tracks 1 to 8 are the MVP. Treat the other 4 takes as retakes, and make tracks 9 to 12 only with what is left.

## One identity

- Every prompt opens the same way: **Japanese coastal fantasy game score at dusk**.
- Core sound everywhere: **koto, shakuhachi, low taiko, soft glassy synth pad**. Shamisen joins only when there is a fight.
- Every prompt is in **D minor**, except track 1, which is in D major (Lior, Dec 23). The model may not obey key or tempo exactly, so judge by ear.
- After take 1, listen before spending more. If `dusk_coast_loop` doesn't sound like Hakuyō, fix that prompt first, because it sets the bar for the rest.
- If a later track drifts in style, use **audio-to-audio**: give it `dusk_coast_loop.wav` as the seed with the new prompt.

## Tracks in priority order

| # | File | Plays | Loop | Generate | BPM | Needed |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `dusk_coast_loop.wav` | Overland, out of combat | 1:29 (32 bars) | 1:45 | 86 | MVP |
| 2 | `overland_combat_loop.wav` | Any pack fight, outdoors and in the cave | 1:00 (32 bars) | 1:15 | 128 | MVP |
| 3 | `village_loop.wav` | Haru's Landing | 1:36 (32 bars) | 1:50 | 80 | MVP |
| 4 | `boss_warden_p1_loop.wav` | Bell Warden, 100% to 45% HP | 1:27 (48 bars) | 1:40 | 132 | MVP |
| 5 | `boss_warden_p2_loop.wav` | Bell Warden, below 45% HP | 1:27 (48 bars) | 1:40 | 132 | MVP |
| 6 | `tide_cave_loop.wav` | Tide Cave, out of combat | 1:47 (32 bars) | 2:00 | 72 | MVP |
| 7 | `shiori_theme_loop.wav` | Shiori finds you on the shore, the cave shrine, after the boss | 1:05 (24 bars of 3/4) | 1:20 | 66 | MVP |
| 8 | `pine_shrine_loop.wav` | Pine Shore Shrine: the two fallen warriors and the class choice | 1:04 (16 bars) | 1:20 | 60 | MVP |
| 9 | `shipwreck_loop.wav` | Waking alone, before Shiori arrives | 1:04 (16 bars) | 1:15 | 60 | If credits are left |
| 10 | `cave_combat_loop.wav` | Its own fight music for the cave | 1:00 (32 bars) | 1:15 | 128 | If credits are left |
| 11 | `victory_sting.wav` | Boss down, first Leaf (no loop) | 0:12 | 0:30 | 66 | If credits are left |
| 12 | `title_loop.wav` | Title screen (none is designed yet) | 1:36 | 1:50 | 80 | If credits are left |

Until 9 to 12 exist: the beach plays only surf and then track 7, cave fights use track 2, the win fades to track 7, and there is no title music.

**Later (not MVP):** short stings for death, level up, quest done and shrine relit (the game's sound effects cover these for now), the test arena (it can reuse track 2), Areas 2 and 3, Dungeons 2 and 3.

## Prompts

Paste the whole block.

### 1. `dusk_coast_loop.wav`
Calm, warm and low: a safe seaside village mood (Lior, Dec 23). Set the length to 1:45. No drums, no tension, D major.

```
TrackType: Music, Japanese coastal fantasy game score at dusk, calm seaside village exploration theme, warm and mellow, relaxed and open, peaceful, low register, soft koto melody in the mid-low range, warm cello, soft alto flute, deep warm pad, gentle rolled-off highs, no shrill high notes, no drums, no tension, no bells, no ambience, D major, 86 BPM, seamless loop
```

### 2. `overland_combat_loop.wav`
Urgent but light; it repeats all the time, so it must not tire. Shamisen riff, taiko, wooden clappers, low pulse bass.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Action combat theme with a tight driving shamisen riff, punchy low taiko, dry wooden clapper accents, a warm pulsing synth bass and short koto flourishes. Focused, agile and tense, a skirmish rather than a war. Steady energy with no intro build and no breakdown, lean clean mix with open midrange, D minor, 128 BPM, seamless loop, instrumental, no vocals
```

### 3. `village_loop.wav`
Safety, lamplight, dry humour. Koto and shakuhachi, soft hand drum, no tension.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Calm fishing village theme with a relaxed lilting koto melody, soft warm shakuhachi, light hand drum and wooden taps, a mellow synth pad. Homely, safe and gently humorous, lanterns lit in a small harbour as evening settles, with a touch of nostalgia. Close warm acoustic mix, unhurried and even, D minor, 80 BPM, seamless loop, instrumental, no vocals
```

### 4. `boss_warden_p1_loop.wav`
Heavy ritual, controlled. **No bells:** the bell is the Warden's attack warning.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Boss battle theme with a heavy taiko ensemble, a relentless low shamisen ostinato, dark pulsing synth bass, short low string stabs and grim shakuhachi calls. Solemn, towering ritual menace in a flooded sea shrine, disciplined and inescapable. Deep powerful low end, clear open midrange, constant drive, D minor, 132 BPM, seamless loop, instrumental, no vocals
```

### 5. `boss_warden_p2_loop.wav`
The weapon wakes: the same fight, brighter and sadder. **Make it with audio-to-audio from the finished take of track 4** so the rhythm and notes stay related. Start the noise level at 0.6; raise it if it sounds too alike.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Final phase boss battle theme with fast double time taiko, blazing shamisen runs, a soaring shakuhachi melody, a bright glassy synth lead and driving sub bass. Heroic golden awakening mixed with tragedy, more intense and more luminous than before. Huge but clean mix, constant forward drive, D minor, 132 BPM, seamless loop, instrumental, no vocals
```

### 6. `tide_cave_loop.wav`
**Generated (Dec 23):** the kept take is the first take of the old track 1 prompt; it sounded like a dungeon.

**Used:**

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Slow exploration theme with a plucked koto melody, breathy shakuhachi phrases that answer it, a soft glassy synth pad and a sparse low taiko pulse. Wistful, lonely and quietly warm with a faint unease, like walking past abandoned shrines at sunset. Spacious airy mix, gentle and steady from start to end, D minor, 86 BPM, seamless loop, instrumental, no vocals
```

**Not used** (the original cave prompt, for a retake):

Submerged, hollow, patient. Low drone, sparse koto, slow taiko heartbeat.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Dark dungeon theme for a flooded sea cave shrine, with a deep bowed cello drone, sparse echoing koto notes, a low distant shakuhachi, a slow muffled taiko heartbeat and a cold glassy synth pad. Submerged, ancient and tense but restrained, long reverb, lots of space, even level with no sudden hits, D minor, 72 BPM, seamless loop, instrumental, no vocals
```

### 7. `shiori_theme_loop.wav`
Calm, brief, kind, and long dead. Solo koto and shakuhachi, no drums.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Tender theme for a gentle shrine maiden spirit, with a solo koto playing slow arpeggios, a soft breathy shakuhachi melody and a very quiet warm synth pad. Fragile, kind and bittersweet, like lantern light on still water. Intimate close mix, drumless and bassless, 3/4 waltz time, D minor, 66 BPM, seamless loop, instrumental, no vocals
```

### 8. `pine_shrine_loop.wav`
Two warriors who died holding their stance. Still, grave, respectful.

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Solemn ruined shrine theme with slow single koto notes, a long low shakuhachi melody, one soft deep taiko stroke every few bars and a faint glassy synth pad. Reverent, grave and still, honouring fallen warriors, with a quiet sense of a choice being offered. Very sparse, wide reverb, D minor, 60 BPM, seamless loop, instrumental, no vocals
```

### 9. `shipwreck_loop.wav`

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Very sparse awakening theme with a lone shakuhachi, occasional single koto notes and a thin cold synth pad. A castaway alone on a grey shore with nothing, disoriented, quiet and uncertain. Mostly space, drumless, D minor, 60 BPM, seamless loop, instrumental, no vocals
```

### 10. `cave_combat_loop.wav`

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Underground combat theme with a tense low shamisen riff, muffled heavy taiko, a dark pulsing synth bass, low cello stabs and cold glassy accents. Claustrophobic and urgent in a flooded cavern, darker than a field skirmish, steady energy, D minor, 128 BPM, seamless loop, instrumental, no vocals
```

### 11. `victory_sting.wav`

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Short victory and remembrance cue: a single taiko stroke, a rising koto phrase, a warm shakuhachi resolving note and a glowing synth pad that fades out. Relief mixed with grief, D minor resolving to D major, 66 BPM, short ending, instrumental, no vocals
```

### 12. `title_loop.wav`

```
TrackType: Music, Japanese coastal fantasy game score at dusk. Main theme with a memorable slow koto melody, an expressive shakuhachi, soft low taiko swells, warm low strings and a glassy synth pad. Mysterious, beautiful and mournful with a thread of hope, D minor, 80 BPM, seamless loop, instrumental, no vocals
```

## Choosing a take

Keep a take if all of these are true:

- No voices or choir-like sounds.
- No bell or chime (bells mean the Warden; a glass chime means Shiori healing).
- No wave, wind or water noise baked in.
- The middle stays at an even energy for at least the loop length.
- A combat or boss track doesn't bury a hit sound played over it.

## Files and the licence trail

- Folder: `Deliverables/audio/music/`. It has a `.gdignore`, so Godot doesn't import the raw files.
- Save the take you keep under the file name above. Other takes worth keeping: `village_loop_t2.wav`.
- Never edit or overwrite a downloaded WAV. Processed copies are made elsewhere.
- `Deliverables/audio/music/SOURCES.md` has a ready line per track with tool, prompt and licence. For each file, fill in the date, the length set and the session share link. If you changed the prompt, paste the one you really used. Add a new line for every extra take you keep.
- The WAVs are large (about 10 MB a minute). Proposal: back them up outside Git and commit only the finished OGG files and `SOURCES.md`.

## Not in the music

- **Ambience** (surf, wind, cave drips, village life) comes from the Sonniss GDC 2026 bundle as separate loops, so it can change by place and never fights the music.
- **The toll that stirs the sea** is a sound effect placed by the story (the game already has `boss_echoing_toll`). Heard far off on the shore, it sets up the boss without any music.

## Later session: loops, volume, wiring in Godot

This is for Claude, on a `claude/<task>` branch.

**Prepare each file**
1. Measure the real tempo. Cut a whole number of bars from the steady middle, dropping the model's intro and ending.
2. Crossfade the material just after the cut into the head (about one beat), so the end flows into the start. Listen to the join three times in a row.
3. Match loudness: exploration and village −16 LUFS, combat and boss −14.5, cave, shrine and Shiori −17.5, true peak −1 dBFS.
4. Export stereo OGG (quality 6) to `assets/music/`, set `loop` on import (not for the sting), and copy the `SOURCES.md` lines into `assets/SOURCES.md`.

**Volume**
- Add a `Music` bus to Master at −6 dB, as `scripts/core/sfx.gd` does for `SFX` (−4 dB). Add a music slider with the settings.
- Turn music down about 6 dB under dialogue and pause, and during the death slow motion.

**Wiring**
- One `Music` autoload that knows the current place and state. Godot's `AudioStreamInteractive` can switch on the next beat or bar; check that it behaves in 4.8 before building a hand-made two-player crossfade.

| Trigger | Change | Fade |
| --- | --- | --- |
| Enter the village, coast, shrine or cave | That place's loop | 2 s |
| `Hero.in_combat()` turns true | Combat loop, on the next beat | 0.5 s |
| Out of combat for 4 s | Back to the place's loop | 2 s |
| Boss fight starts | Boss phase 1 (the combat loop never plays here) | 0.4 s |
| `phase_changed(2)` from the Bell Warden | Phase 2 **from its start**, on the next bar | one beat |
| `phase_changed(1)` (fight reset) | Boss off, cave loop | 1 s |
| Boss dies | Sting if it exists, then Shiori | 2.5 s |

Don't start phase 2 at phase 1's playback position (v1 did): two generations are not sample-aligned.
The 4 s delay stops the music flapping between packs. The island, village and cave aren't built yet, so until then only the combat and boss triggers can be tried, in the arena.

**Also:** update bible chapter 11 (it still lists v1's six tracks).
