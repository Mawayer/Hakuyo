# Hakuyō · Astra 01

Proposal for `config/hero_moves.cfg`. Replace the seven named sections in place, including the old flat-cut comments. The four source files on `main` and `claude/chatgpt-pipeline` had identical GitHub blob IDs. All event, chain, cancel and end times stay as shipped.

## Grip and guard

The old fist floated ahead and the point flared right. The new wrist moves from (0.280, 0.510, 0.130) to (0.220, 0.435, 0.045) m, 6 cm inward, 7.5 cm lower and 8.5 cm back. In profile the fist sits beside the belt, nearly under the shoulder, with the elbow behind it. The point leads by about 18° outward and 10° up. The edge faces down. Keep the existing palm attachment and finger curl.

Block explicitly keyed the old grip. Its replacement keeps the sword by the hip through recoil. `[clip_hurt]` inherits both arms via `arm="idle"`. Leave it and `[clip_roll]` intact.

## Beats in clip seconds

Frames are zero-based at 60 Hz. F10–11 and F16–17 bracket events between samples.

| Move | Load | Contact or release | Exit |
|---|---|---|---|
| Combat idle | 0.000 side guard | 0.450–0.900 knees sink 14 mm in total, point settles last | 1.350 rise, 1.800 exact loop |
| Cut 1 | 0.105–0.133 coil right, point above the shoulder | **0.200 F12** unwind down-left through centre instead of sweeping level | 0.256 low outside left, 0.300 chain, 0.450 guard |
| Cut 2 | 0.000 inherit cut 1, 0.043–0.126 lift outside the left cheek | **0.200 F12** drive down-right from the opposite shoulder, breaking the flat return | 0.253 low right, 0.300 chain, 0.450 guard |
| Cut 3 | 0.138–0.168 hold the point high beside the head during the leap | **0.250 F15** land and fold forward into a steep chop in place of the wide cleave | 0.308 knees absorb the stop, 0.440 guard for restart, 0.600 end |
| Shield Counter | 0.000 held block, 0.040 catch high, 0.087 compress behind the angled rim | **0.180 F10–11** left shoulder drives the face square, sword hand trails the hip | 0.204 brace, 0.247 rebound replaces the long push, 0.340 covered, 0.450 guard |
| Crescent | 0.167–0.202 coil low right, plant before drawing | **0.279 F16–17** rise through centre to launch the wave | 0.349–0.394 high left pause separates the release from recovery, 0.510 feet home, 0.6944 guard |
| Shield block | 0.000 guard, 0.120 cover | 0.260 sway limit, 0.310 recoil without casting the sword outward | 0.420 held cover matches Counter entry |

## Checks and first review

- Cut 1 → 2 and 2 → 3 share the full 0.300 pose and neutral feet. No hip `step`. The game supplies travel. Check the foot plants with a shortened lunge near a target.
- Numerical check of keyed directions and 60 Hz interpolation gave a maximum blade turn of 46.6° between keys (rounded up) and under 30° per sample. The highest right wrist was below 0.612 m. These are pose targets before skeleton solving.
- At each cut's impact the point aims slightly across the centreline to compensate for the right-hand offset. With an estimated 0.50 m wrist-to-tip distance, the three tips project roughly 0.80, 0.80 and 0.81 m forward at heights of 0.57, 0.57 and 0.54 m. Actual prop transforms, swept reach and arcs need measurement.
- Two format exceptions preserve playback. Crescent uses the exact 0.6944 end on both tracks. Block ends in held cover because recoil feeds back into block. The looping idle repeats its first pose.
- Inspect the grip in side view during idle, jog and hurt. Then check cut 2 at 0.126, cut 3 at 0.168 and 0.308, Counter at 0.180 from mid-recoil, and Crescent at 0.279 and 0.394. Counter matches settled block exactly. Earlier entries depend on the existing blend.
- No game preview or bake here. Verify wrist roll, head and torso clearance and the 5 cm shield gaps with `--bake-moves`, then run `--measure-hits` and the autotests. The measured fields belong to that pass.
