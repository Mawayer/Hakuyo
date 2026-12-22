# Hit-stop recommendation

Proposal only. The clips and `moves_patch.cfg` contain no hit-stop, and no contact frame moved. The stage preview (key **I**) and the `*-hitstop.gif` files show it.

## Values

| Hit | Game now | Proposed | Held at 60 Hz |
|---|---:|---:|---:|
| Combo cut 1, cut 2 | 0.029 s | **0.033 s** | 2 frames |
| Combo cut 3 | 0.029 s | **0.050 s** | 3 frames |
| Combo cut 4 | 0.060 s | **0.083 s** | 5 frames |
| Flurry, 10 rapid hits | 0 | **0** | none |
| Flurry fan (F56) | 0.045 s | **0.067 s** | 4 frames |
| Passing Cut, left (F5) | 0.030 s | **0.033 s** | 2 frames |
| Passing Cut, right (F13) | 0.046 s | **0.083 s** | 5 frames |
| Spiral, turn 1 / turn 2 | 0.043 s per victim | **0.033 / 0.050 s**, once per turn | 2 / 3 frames |
| Roar shout (F30) | 0 | **0.067 s** if at least one enemy is hit | 4 frames |

- **Flurry stays at zero on the rapid hits.** Even one held frame per hit would add 10 frames to a 66-frame move and blur the rhythm.
- **Spiral once per turn.** Its victims are struck on different frames as the blade sweeps, so a stop for each one would stutter in a crowd.
- The full combo gains 12 frames (0.2 s) if all four cuts land. Misses cost nothing.

## Where it goes

All in `scripts/actors/hero.gd`, using the existing `Fx.hit_stop` and `TimeManager` path (3% speed, real-time duration). Line numbers are from the main folder at `6767b2d`.

1. Combo: `_arr(&"hitstop", i)` near line 1467. Return `[0.033, 0.033, 0.050, 0.083][i]` for the Duelist only.
2. Passing Cut: `_rush_slash`, near line 2359. `0.083 if second else 0.033`.
3. Flurry: near line 2425. `0.067 if fan else 0.0`.
4. Spiral: near line 1003. Set `hit.hitstop` only for the first victim of each turn, otherwise 0. The Guardian's slam uses the same line through `flow.slam_stop`; leave that branch alone.
5. Roar: its hit is set to 0 near line 840. Request the stop once after the target loop.

## Check when applying

- `Fx.hit_stop` skips a hit that kills. A finisher that kills therefore has no stop. Keep that, or exempt finishers: your call.
- The stop slows global time, including enemy telegraphs. Confirm that dodge and buffer windows still feel fair during a 5-frame stop.
- The preview freezes fully. The game runs at 3%, so it will creep very slightly.
