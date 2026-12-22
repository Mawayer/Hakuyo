# Hakuyō Music Plan — The Dusk Coast

Plan date: 2026-12-22 · Deliverable: `Deliverables/audio/01-sound-pass/MUSIC_PLAN.md`

## Why Text Prompts Instead of Synthesized Tracks?

Following the task's rule (*"Make loopable tracks only if you can do it well yourself or find CC0 ones. Otherwise write a ready-to-use text prompt for a music generator for each track"*), this pass delivers **music production specs and copy-paste-ready generator prompts** rather than Python-synthesized music loops. Procedural NumPy/SciPy synthesis excels at crisp impacts, bells, whooshes, and chimes, but cannot yet match the expressive bow/pluck nuances of shamisen, koto, shakuhachi, and taiko needed for Hakuyō's permanent soundtrack.

No third-party tracks with unclear licences were downloaded.

---

## Overall Musical Identity & Production Pillars

- **World tone:** *Dusk Coast* — a Japanese-inspired coastal island of shrines, torii gates, sea caves, and grieving spirits, blended with a **clean futuristic MMORPG** atmosphere (luminous synth pads, subtle crystalline arpeggios, crisp sub-bass discipline).
- **Acoustic core:** Shamisen, koto, shakuhachi, taiko, bronze *bonshō* temple bell, glass *fūrin* chimes.
- **Scale language:**
  - **D / A In-sen** (D–E♭–G–A–C) for eerie caves, cultists, and the Bell Warden.
  - **D Hirajōshi** (D–E–F–A–B♭) for poised combat focus and tender Shiori spirit moments.
- **Combat SFX headroom:** Keep the **1.2 kHz – 4.2 kHz** midrange uncluttered in combat tracks so sword/pike strikes, blocks, and boss bell telegraphs cut straight through.
- **Format & mastering targets (when generated and exported):**
  - `44,100 Hz`, stereo `.ogg` (Ogg Vorbis, quality 6 / ~192 kbps)
  - Integrated loudness: **`-16 LUFS`** (combat/boss tracks `-14.5 LUFS`, Shiori/cave tracks `-17.5 LUFS`)
  - True peak: **`-1.0 dBFS`**
  - Seamless loop tails (export a natural reverb tail trimmed and crossfaded into the intro, or use Godot's `loop_offset`).
- **Strictly instrumental:** No vocals, no choir lyrics, no spoken word (aligned with Hakuyō's "no voice acting" design rule).

---

## Track-by-Track Plan

### 1. Combat Arena (`bgm_arena.ogg`)

| Property | Spec |
|---|---|
| **Where** | Permanent combat test arena (`D81`, `scenes/main.tscn`) |
| **Mood** | Focused, poised, kinetic, training-ground elegance with a futuristic-shrine pulse |
| **Tempo / Meter** | **118 BPM**, 4/4 |
| **Key / Mode** | **D Hirajōshi** |
| **Instruments** | Tight shamisen rhythmic ostinato, crisp wooden *hyōshigi* / rim clicks, restrained low taiko groove, clean futuristic holographic pluck arpeggiator, warm sub-bass pulse, airy koto flourishes |
| **Loop Length** | **1:05** (32 bars at 118 BPM = 65.08 s) |
| **Transition** | Fade in 0.8 s on arena load; stays energetic without becoming exhausting during long tuning sessions |

**Ready-to-Use Generator Prompt:**
> Strictly instrumental video game action RPG training arena theme, 118 BPM, 4/4 time, D Hirajoshi Japanese minor pentatonic scale. Mood: focused, kinetic, poised, crisp futuristic shrine aesthetic. Instruments: tight rhythmic shamisen pluck ostinato, clean wooden hyoshigi clicks and restrained deep taiko groove, subtle shimmering sci-fi holographic synth arpeggio in the background, warm tight sub-bass pulse, delicate koto counter-phrases. Clean modern MMORPG production, spacious midrange so combat sound effects stay clear, steady energy without chaotic buildup, no drums dropping out completely, designed to loop seamlessly after 32 bars (about 1 minute 5 seconds). Mastered warm and balanced, zero vocals, no singing, no spoken word, no heavy electric guitar.

---

### 2. Open World — Dusk Coast (`bgm_dusk_coast.ogg`)

| Property | Spec |
|---|---|
| **Where** | Haru's Landing (hub shrine) & Area 1: Pine Shore |
| **Mood** | Wistful twilight beauty, eerie stillness laced with quiet warmth and dry solitude |
| **Tempo / Meter** | **86 BPM**, 4/4 |
| **Key / Mode** | **A In-sen / Aeolian** |
| **Instruments** | Intimate solo shamisen melody, breathy distant shakuhachi phrases, gentle coastal wind and soft tide drone, sparse glass koto harmonics, glowing translucent futuristic ambient pad, occasional soft frame drum |
| **Loop Length** | **1:52** (40 bars at 86 BPM = 111.63 s) |
| **Transition** | 2.0 s crossfade from arena/menu; low-pass gently near shrines for extra warmth |

**Ready-to-Use Generator Prompt:**
> Strictly instrumental Japanese coastal fantasy MMORPG exploration music, Dusk Coast twilight atmosphere, 86 BPM, 4/4 time, A minor / In-sen scale. Mood: wistful, serene yet subtly eerie, grieving dusk warmth with quiet wonder. Instruments: intimate plucked shamisen theme, breathy soulful shakuhachi flute melody with long silences, delicate koto harmonics, soft atmospheric ocean breeze and distant surf ambience woven into a warm futuristic crystalline synth pad, very gentle sparse low drum pulse. Polished modern indie action RPG score reminiscent of an empty seaside shrine at sunset, airy spacious mix with lots of breathing room, seamless loop structure around 40 bars (about 1 minute 52 seconds), zero vocals, no humming, no choir, no abrupt ending.

---

### 3. Tide Cave — Dungeon 1 (`bgm_tide_cave.ogg`)

| Property | Spec |
|---|---|
| **Where** | Tide Cave (7-room dungeon prior to Bell Warden chamber) |
| **Mood** | Submerged sea-cavern dread, damp echoing stone, ancient forgotten sanctuary |
| **Tempo / Meter** | **74 BPM**, 4/4 |
| **Key / Mode** | **D In-sen** |
| **Instruments** | Deep bowed contrabass/cello drone, echoing water-drop & cavern wind ambience, sparse reverberant koto notes, muffled distant bronze *bonshō* bell swells, muted heartbeat taiko pulse, subtle cold futuristic shimmer texture |
| **Loop Length** | **1:44** (32 bars at 74 BPM = 103.78 s) |
| **Transition** | Crossfade 2.0 s on dungeon entry; fades out quickly over 1.2 s when entering Boss 1 chamber |

**Ready-to-Use Generator Prompt:**
> Strictly instrumental dark dungeon ambience and exploration music for a flooded Japanese sea cave shrine, 74 BPM, 4/4 time, D In-sen scale. Mood: submerged dread, cavernous mystery, ancient and hollow with quiet tension. Instruments: deep resonant low bowed drone, subtle reverberant water droplets and hollow cave tide wind, sparse echoing plucked koto motifs, muffled distant bronze temple bell tolls, faint slow subterranean taiko heartbeat, delicate icy futuristic synth shimmer. Cinematic action RPG dungeon underscore, dark yet crisp mix, steady atmospheric momentum without jump-scares, designed to loop seamlessly around 32 bars (about 1 minute 44 seconds), strictly no vocals, no chanting, no melodramatic orchestra hits.

---

### 4. Boss Phase 1 — The Bell Warden (`bgm_boss_warden_p1.ogg`)

| Property | Spec |
|---|---|
| **Where** | Tide Cave boss chamber (`boss_bell_warden.gd`, 100% → 45% HP) |
| **Mood** | Solemn, imposing, menacing ritual combat — heavy, disciplined, inescapable |
| **Tempo / Meter** | **132 BPM**, 4/4 |
| **Key / Mode** | **D In-sen / Phrygian** |
| **Instruments** | Heavy synchronized taiko ensemble, aggressive driving shamisen riff, ominous low bronze *bonshō* bell downbeats, dark pulsing futuristic bass synth, taut low strings staccato, sparse biting shakuhachi accents |
| **Loop Length** | **1:27** (48 bars at 132 BPM = 87.27 s) |
| **Transition** | Hard-start or 0.4 s fade on boss aggro; **beat-matched crossfade into Phase 2** at 45% HP (`phase_changed(2)`) |

**Ready-to-Use Generator Prompt:**
> Strictly instrumental action RPG boss battle music, Phase 1, 132 BPM, 4/4 time, D In-sen / Phrygian minor scale. Mood: solemn, towering, menacing Japanese shrine ritual combat, heavy and disciplined. Instruments: thunderous synchronized taiko war drums, relentless aggressive shamisen ostinato riff, ominous deep bronze bonsho temple bell strikes on key downbeats, tight pulsing dark futuristic bass synth, tense low staccato strings, eerie low shakuhachi warning swells. Crisp modern Japanese action RPG boss score, punchy low end, clear midrange room for weapon clashes and bell telegraphs, consistent intense drive ready to transition seamlessly into a higher-energy phase 2, 48-bar loop structure (about 1 minute 27 seconds). Zero vocals, no chanting, no choir, no lyrics, no cartoon chiptune.

---

### 5. Boss Phase 2 — The Bell Warden Awakened (`bgm_boss_warden_p2.ogg`)

| Property | Spec |
|---|---|
| **Where** | Tide Cave boss chamber (`boss_bell_warden.gd`, < 45% HP after Weapon Awakening) |
| **Mood** | Tragic grandeur colliding with heroic Kintsugi gold awakening — faster, brighter, heartbroken |
| **Tempo / Meter** | **132 BPM**, 4/4 *(locked to Phase 1 for seamless crossfade!)* |
| **Key / Mode** | **D In-sen / Minor** *(locked to Phase 1!)* |
| **Instruments** | Relentless double-time taiko + crisp hybrid electronic percussion, blazing fast shamisen runs, soaring tragic shakuhachi melody, bright crystalline futuristic synth lead counter-melody (Kintsugi gold motif), roaring sub-bass, resonant ringing bronze temple bells |
| **Loop Length** | **1:27** (48 bars at 132 BPM = 87.27 s) |
| **Transition** | Beat-matched 0.8 s crossfade from Phase 1 on `phase_changed(2)`; fades out 2.5 s into Track 6 (Shiori) after boss defeat |

**Ready-to-Use Generator Prompt:**
> Strictly instrumental action RPG final phase boss battle music, Phase 2 climax, EXACT 132 BPM, 4/4 time, D minor / In-sen scale. Mood: tragic grandeur, desperate heroic awakening, emotional yet ferocious, golden light breaking through dark sea cave storm. Instruments: relentless fast double-time taiko drums layered with tight modern hybrid percussion, blistering rhythmic shamisen arpeggios, soaring emotional shakuhachi lead melody, luminous crystalline futuristic synth counter-melody evoking molten gold, driving deep sub-bass, dramatic ringing bronze temple bell accents. High-impact modern Japanese MMORPG boss production, crisp separation, intense forward drive throughout, seamless 48-bar loop (about 1 minute 27 seconds). Zero vocals, no choir, no chanting, no screeching distortion guitars.

---

### 6. Shiori Moments (`bgm_shiori.ogg`)

| Property | Spec |
|---|---|
| **Where** | Tide Cave shrine interludes, Shiori healing cutscenes, post-Bell Warden reflection line (`D97`) |
| **Mood** | Fragile, grieving, luminous spirit tenderness — bittersweet peace |
| **Tempo / Meter** | **68 BPM**, 3/4 (gentle waltz sway) |
| **Key / Mode** | **D Hirajōshi** |
| **Instruments** | Intimate solo koto fingerpicking, delicate glass *fūrin* wind chimes, breathy tender shakuhachi solo motif, ethereal warm futuristic ambient pad, faint coastal breeze |
| **Loop Length** | **1:11** (20 bars of 3/4 at 68 BPM = 52.94 s, or 26 bars ≈ 1:09) |
| **Transition** | Gentle 2.5 s crossfade; low volume (`-3 dB` trim vs open world) so dialogue text blips remain soft and clear |

**Ready-to-Use Generator Prompt:**
> Strictly instrumental tender Japanese spirit shrine maiden theme, 68 BPM, gentle 3/4 waltz feel, D Hirajoshi minor pentatonic scale. Mood: fragile, grieving, bittersweet, luminous and comforting like lantern light on quiet water. Instruments: intimate delicate solo koto arpeggios, subtle sparkling glass furin wind chimes, soft breathy emotional shakuhachi flute melody, warm airy ethereal futuristic ambient synth pad, faint whisper of distant dusk sea breeze. Minimalist modern indie RPG emotional interlude, pure acoustic-electronic intimacy, NO drums, NO heavy bass, seamless gentle loop around 1 minute 10 seconds, zero vocals, no humming, no music box clichés.

---

## Godot 4.8 BGM Integration Blueprint (for Claude)

When the generated `.ogg` tracks are imported into `res://assets/music/`:
1. **Bus setup:** Add a `"Music"` bus sending to `"Master"` at **`-6.0 dB`** (keep `"SFX"` at **`-4.0 dB`** so combat always stays foregrounded).
2. **Import settings:** For each `.ogg`, enable `loop = true` and set `loop_offset` inside the `.ogg.import` file (or via `AudioStreamOggVorbis.loop = true` at load time).
3. **Dual-player crossfader autoload (`Music`):**
   - Two `AudioStreamPlayer` nodes (`_a`, `_b`) on bus `"Music"`.
   - `play_track(id: StringName, fade_s := 1.5, sync_pos := false)`.
   - On `boss_bell_warden.phase_changed` (`phase == 2`), call `Music.play_track(&"boss_warden_p2", 0.8, true)` so Phase 2 starts at the **exact same playback position** (`_a.get_playback_position()`) as Phase 1 — seamless 132 BPM beat-matched escalation.
   - Optional: duck `"Music"` bus by `-3 dB` while the game is paused (`Esc`) or during `hero_death` slow-motion (`0.3×`).
