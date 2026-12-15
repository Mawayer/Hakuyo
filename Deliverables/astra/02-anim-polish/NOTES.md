# Brief 02 · Animation handoff to Claude

Built against [Mawayer/Hakuyo main at ceb6bb3](https://github.com/Mawayer/Hakuyo/commit/ceb6bb302cdc5ad300a44ed0f49b73e307f71702), including [PR #34](https://github.com/Mawayer/Hakuyo/pull/34). The files here are proposals. Apply accepted sections in Claude’s separate worktree.

## Files in this folder

| File | What changed |
|---|---|
| [moves_patch.cfg](moves_patch.cfg) | Seven whole replacement sections for the three cuts, block, Counter, Crescent and fist guard. Adds one new section, `[move_left_jab]`. |
| [optional_right_straight.cfg](optional_right_straight.cfg) | Optional new `[move_right_straight]` with a matching exit into the jab. The primary proposal keeps the original right punch. |
| [CAMERA_STUDY.md](CAMERA_STUDY.md) | Three framing proposals, viewport estimates, visual priorities and a comparison against the current arena. No camera changes. |
| [PLAN.md](PLAN.md) | Approved direction, PR #34 context and the additions requested at implementation. |
| [NOTES.md](NOTES.md) | Clip mapping, proposed mechanics and effects, numerical checks, uncertainties and integration tests. |

The six images in `Deliverables/references/` were already present. Astra did not create them in this session and could not establish ownership. They were left in place. No external assets or credits were used.

## Applying the animation data

Replace sections by name in `config/hero_moves.cfg`, removing obsolete comments with each section. Add the new jab once, next to the fist guard. Preserve settings, combat idle, hurt, roll, gear offsets and hand curl. Keep `grip=1` on unarmed poses. Their `blade` and `edge` describe the right thumb and knuckles. The left wrist uses `lhand`. Both props remain hidden while unarmed.

### Clip entries for Claude

In `config/assets.cfg` under `[hero]`, replace the named lines in `clips` with these authored fields. Keep one line per entry. Rebuild and immediately remeasure before play. The measuring tool adds the derived fields. The old hit windows belong to different poses and times.

```ini
"sw_cut1": {"clip":"sword_cut1","start":0.0,"impact":0.2166667,"chain":0.33,"move_cancel":0.44,"end":0.495},
"sw_cut2": {"clip":"sword_cut2","start":0.0,"impact":0.2166667,"chain":0.33,"move_cancel":0.44,"end":0.495},
"sw_cut3": {"clip":"sword_cut3","start":0.0,"impact":0.2833333,"chain":0.484,"move_cancel":0.594,"end":0.66},
"crescent": {"clip":"crescent","start":0.0,"impact":0.35,"end":0.7654},
"punch_left": {"clip":"left_jab","hand":"left","start":0.0,"impact":0.133334,"speed":0.95,"chain":0.27,"move_cancel":0.27,"end":0.44},
```

Keep `attack_sets={"unarmed": ["punch1", "punch_left"]}`, the left hitbox bones, `punch1`, `punch3`, block and Counter mappings. The new jab replaces the slice of `punch3` at 1.18–1.62 s. The name `punch_left` must still start with `punch` for the measurement tool. The actual clip name is `left_jab`.

**Optional comparison only.** If the original right punch sweeps too far across the chest during the blend, add the separate right straight section and substitute this line for the logical `punch1` entry. This preserves the original relative timing by subtracting its old 0.50 s start. Re-bake and measure again. Keep the original model clip available.

```ini
"punch1": {"clip":"right_straight","hand":"right","start":0.0,"impact":0.25,"speed":1.0,"chain":0.34,"move_cancel":0.834,"end":1.11},
```

## Timing and game-side specs

### Sword rhythm

- Apply the 10% extension once through the new clip lengths and event table. Keep normal sword speed at 1×. Existing `attack_times` reads the table. Do not add a second speed change. Retain the F3 speed multiplier.
- At normal speed, buffered start times are 0, 0.330 and 0.660 s. Without hit-stop, the third cut opens a new combo at 1.144 s or finishes at 1.320 s. These are ideal clip times. Physics ticks and blends can shift observed frames.
- Keep contact quick. The first two contacts move one 60 Hz frame later, the last two frames later. Preserve fractional times in the file. The apex of a diagonal sweep can shift by a measurable angle if keys are rounded. Keep lunge distances 0.25 / 0.30 / 0.85 m and durations 0.10 / 0.10 / 0.12 s. The existing impact rule starts travel at about 0.087 / 0.087 / 0.133 s. Foot tracks account for the clip lag.
- Cut 1 guides the elbow into the turn earlier. Cut 2 settles on the right before the chain. Cut 3 distributes the return over several keys and reaches guard at 0.484. Preserve both handoffs, the cut 3 restart and all three measured arcs.

### Block and Shield Counter

- Block holds at 0.120 s. The shield centre moves from 0.260 to 0.327 m forward and drops from 0.550 to 0.523 m. Lean increases from 6° to 9°. Keep sway to 0.260, then use the existing 0.260–0.420 recoil track. On a real block the rim yields in the first 40 ms, braces for about 40 ms and returns to cover.
- Keep `counter_window_time` at 1.8 s by default, adjustable by F3. That is the time to accept E after a valid block. The 0.450 s action fits comfortably inside it on immediate input. A late valid E must still finish after the input deadline. Never shorten the eligible window, replay the enemy blow or stretch the pose to fill the timer.
- Counter starts at held block. On immediate E, blend from the current shield pose. Catch at 0.040, compress and hold from 0.075 to 0.106, accelerate through the shoulder, bash at 0.180, brace through 0.215 and rebound. Keep travel 0.35 m over 0.14 s with the existing obstruction clamp. Retain roll / block or attack / movement cancels at 0.280 / 0.340 / 0.380 s.
- **Effects proposal.** Anchor the initial spark to the real shield contact or disc centre on block. Use a short gold forward fan at 0.180 s from the shield rim. Replace the current 90° slash cue with a directional pulse bounded by the existing 105° sector and 1.85 m gameplay reach from the hero. Fade within 0.19 s. No second hit, radial damage or added range. Use the existing 0.072 s hit-stop and 0.45 shake on connection. Trigger the camera response once per bash even against a group. Keep the visual brace separate from hit-stop. A miss gets no contact freeze.

### Crescent

- Let the point settle low behind the hip while the lead foot plants at 0.250. Accelerate from 0.257 through release at 0.350, carry the arc high to 0.471, then return to guard by 0.7654. The extra 0.071 s is in preparation.
- In `scripts/actors/hero.gd`, keep release tied to the clip event. Keep free roll cancellation before release. Spend 9 MP and start the 3 s cooldown only on release. Shift post-release gates by the same 0.071 s to roll after 0.431, block or attack after 0.511, movement after 0.581 s. Equivalently use offsets +0.081, +0.161 and +0.231 from release.
- Set wave speed from 14 to **11 m/s** in both `scripts/actors/crescent_wave.gd` and `scripts/crossing/crossing.gd`. Keep 6 m range, 0.60 m half-width, first-target stop and existing damage. Use 6/11 s for maximum travel time. From button press to maximum range is about 0.895 s. Stop the travelling effect at first contact or expiry.
- Replace the competing red and violet rims with one prominent warm gold leading edge and a softer, shorter fading trail. Match the sword’s rising arc at release. Keep the projected path aligned with the live hit shape. Preserve enemy warning colours and keep the ground visible.

### Fists

- The relaxed guard puts the left fist ahead, right fist under the cheek and elbows down. The 1.6 s loop returns to the same pose. The jab uses a left shoulder drive, a short extension at 0.133334 s and a direct retraction to the new guard. Keep the 0.30 s buffered restart pause. Earliest right and left contacts are about 0.250 and 0.480 s after the first click. The queued pair ends at about 0.803 s without hit-stop.
- Check both immediate and late second clicks. The original `punch1` is an imported motion. Its wrist crosses the torso at the current chain and its local rotations differ from the new jab’s first pose. The 40 ms in-game blend is a review risk. The optional right straight starts on the new guard and shares the jab’s exact entry at 0.340 s. Use it only if the comparison warrants changing the right motion.

## Verification

Astra checked the saved key lists and reconstructed the upper-body pose solve numerically in memory from the GitHub hero skeleton, idle clip, prop geometry and baker equations. The check sampled at 60 Hz and interpolated the attack path at 120 Hz using the measurement tool’s speed thresholds. It reproduced the old wrist spikes, negative disc gaps and three recorded sword arcs. These are independent estimates before Godot import, animation blending and gameplay.

| Check | Main | Proposal estimate |
|---|---:|---:|
| Cut 1 worst right wrist rotation per frame | 30.2° at 0.150 | 22.8° overall, 17.4° at the retimed problem frame |
| Cut 3 worst right wrist rotation per frame | 31.4° at 0.417 | 28.4° overall, 18.5° at 0.450 in recovery |
| Block minimum disc to head gap | −2.3 cm | +5.5 cm |
| Counter minimum disc to head gap | −1.8 cm | +5.8 cm |
| Cut 1 / 2 / 3 arcs | 143.4° / 113.5° / 70.3° | 143.4° / 113.5° / 70.3° |
| Cut 1 / 2 / 3 reach | 0.78 / 0.79 / 0.79 m | 0.78 / 0.79 / 0.79 m |

No intended arc change. The closest sampled buckler vertex to the head sphere was about 5.0 cm in block and 5.1 cm in Counter. Estimated hit windows are 0.150–0.267, 0.167–0.283 and 0.217–0.333 s. Estimated jab reach is 0.45 m versus 0.46 m for the borrowed clip. Let Godot write the measured fields.

### Checks for Claude and Neon

1. In Claude’s worktree run `run_game.bat -- --bake-moves --verify`. Inspect local arm turns, held block, recoil, immediate and late Counter, both wrist fixes, fist guard and the jab. Check the buckler against the visible head and hair. Check the sword and arm stay at least 5 cm from the disc in equipped moves.
2. Run `run_game.bat -- --measure-hits` and compare all three arcs to PR #34. Flag any difference to Lior before acceptance. Inspect reach, active frames and the correct fist on each punch. Verify a queued combo, late inputs, near-target foot plants and grounded recovery, then repeat at F3 speed 2×.
3. In the arena use I to remove the sword, punch twice, buffer during the pause, re-equip and cut. Check E with a shield at both ends of the F3 window and after expiry. Check a crowded bash with T then B. Test Q against nearby and distant enemies, roll just before release, and check MP and recovery after release in both modes.
4. Run `tools/run_autotest.ps1` and `run_game.bat --headless --fixed-fps 60 -- --probe-trial` one at a time. Report actual results and close-ups. Astra did not run Godot, produce a baked resource, test animation blends, verify live camera framing, or edit the game.
