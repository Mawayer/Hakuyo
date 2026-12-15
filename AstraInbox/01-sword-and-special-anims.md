# Brief 01: sword grip, sword cuts, Shield Counter, Crescent

You are Astra, the animator on a small team making a Godot 4.8 action game (a chibi knight, 1.16 m tall, fighting masked cultists). The hero's moves are not recorded clips: they are written by hand as **key poses in a text file**, and a tool turns them into animation. You cannot run the game. Your job is to write better key poses **in the exact text format below**, so they can be pasted straight into the game's file. Spend no credits and generate no images or models: text and numbers only.

## What to improve (playtest notes)

1. **The sword grip looks wrong.** The hero does not look like he is really holding the sword. He should hold it **at his side like a real grip**: hand at about hip/waist height beside the body, wrist natural, blade pointing forward and slightly outward, not floating out in front.
2. **The three sword cuts look too side-on.** Today all three are flat, horizontal sweeps at chest height (the blade stays near horizontal the whole time). They should look like someone **really striking with a sword**: diagonal and overhead strikes with a visible raise (wind-up), a committed downward or diagonal strike through the target, and a follow-through, with the body (hips, spine, shoulders) driving it.
3. **Shield Counter** needs a **completely new, much nicer look** (a shield-bash counter: the hero has just blocked, then answers).
4. **Crescent** (a sword move that sends out a ranged wave) needs **work to look better**.

## Paths to read on GitHub

Read these from the GitHub repo `Mawayer/Hakuyo`, branch `main` (if you cannot reach GitHub, ask the user to paste them):

1. `config/hero_moves.cfg`, the whole file (234 lines): every move written as key poses, in the format described below. This is the file you are improving.
2. `tools/pose_baker.gd`, the first 60 lines (the comment block at the top that defines every key field; read the rest only if you need it). It is the format's reference.
3. `config/assets.cfg`, from `[hero]` to `[environment]`: the clip timing table (`clips={...}`), the props `[prop_sword]` and `[prop_buckler]` (how the sword and shield sit in the hands) and the `hand_curl` line.
4. Optional: `scripts/actors/hero.gd` (functions `_try_counter`, `_tick_counter`, `_try_crescent`, `_tick_crescent`, `attack_times`) for exactly how the game uses the timings.
5. Optional, if the user can attach them: two or three screenshots of the current game (hero idle with the sword out, and mid-swing). The look is described in words below, but a picture helps for the grip.

You may only write in `C:\AI PROJECTS 2027\ChibiValley\Deliverables\astra\01-sword-and-special-anims\`. Do not edit anything else, and do not run git or open pull requests.

## How the moves are defined (the format)

Everything is in `config/hero_moves.cfg` (INI-like, read by Godot's ConfigFile). One section per move, `[move_<name>]`, holding a `keys=[ ... ]` list of key poses and, for moves that step, a separate `feet=[ ... ]` list. The tool solves each key pose on the skeleton (two-bone arm IK, spine/hips for the body), blends between keys with the chosen ease, and samples at 60 fps.

All vectors are in the **hero's own space, in metres**: x = to the hero's right, y = up from the floor, z = forward (toward the target). The hero is 1.16 m tall. Right shoulder at about (0.13, 0.67, 0.04), left shoulder (-0.11, 0.66, 0.03), arm reach 0.27 m, head from 0.78 m up, blade 0.40 m long (the prop is 0.62 m overall, grip included). Keep hands **below 0.62 m high when in front of the body**, so the arms never cross the oversized head.

A key (one `{...}` line) can set:

| Field | Meaning |
|---|---|
| `t` | time in seconds (required) |
| `ease` | how motion arrives at this key: `"inout"` (default), `"in"`, `"out"`, `"linear"` |
| `hand` | right hand (the grip) position, Vector3 |
| `blade` | direction the blade points, Vector3 (a direction, roughly unit length) |
| `edge` | direction the cutting edge faces (the way the cut travels), Vector3 |
| `elbow` | right elbow hint (direction from the shoulder); keeps the elbow from flipping |
| `shield` | left shield centre position; `face`: direction the shield's face points |
| `shield_across` | direction the left forearm runs (elbow to hand), default `Vector3(1, 0.15, 0)` |
| `lelbow` | left elbow hint |
| `drop` | hips lower by this many metres; `step`: hips forward (not used in cuts: the game moves the hero) |
| `twist` | upper-body turn in degrees, `+` = to the hero's left, spread over hips and spine |
| `lean` | forward lean in degrees; `head`: extra head turn in degrees (`+` = left) |
| `lfoot` / `rfoot` | foot offset in metres from its standing position, only in `feet` lists or on keys |

A field left out on a key keeps its previous key's value. On a move's **first** key, a missing field, or the word `"idle"`, means "the combat idle's first key" (the guard pose). A move should end on a key that sets the fields to `"idle"` so it returns to the guard. Write `"idle"` as a quoted string, as in the current file. Moves that must loop use `loop=true` and their last key repeats the first.

The `feet=[ ... ]` list is timed separately from the arms and only has `{"t", "ease", "lfoot", "rfoot"}`: small steps that go with the game's lunge (feet stay planted on the floor and only travel while lifted).

The tool also checks every frame for **clearance**: it prints the closest gap between the blade or right forearm and the shield, head and torso, and warns when the blade or forearm gets within 5 cm of the shield, or when the blade turns more than 70 degrees in one frame. Keep keys on a sweep **no more than about 50 degrees of blade turn apart**, and keep the shield out of the blade's path (see how the existing cuts tuck the shield across the chest while the blade is on the right and swing it down to the left hip, facing out, while the blade is on the left).

## Current state (what exists)

**Combat idle** (`[move_combat_idle]`, looping 1.8 s; also the upper body of the combat walk/jog and the pose every move starts and ends on). First key: hand `(0.28, 0.51, 0.13)`, blade `(0.78, 0.31, 0.53)` (out to the right, forward, tip up), edge `(-0.55, 0, 0.83)`, elbow `(0.88, -0.45, -0.18)`, shield `(-0.18, 0.52, 0.17)`, face `(-0.28, 0.06, 0.96)`, twist -8, lean 4, drop 0.015. The hand is at chest height and far in front of the body, so it looks like he is holding the sword out in the air rather than gripping it at his side. **Changing this changes the start and end of every move**, so any new idle must still work as the first and last pose of the cuts, the block, Counter and Crescent. Also note the shield block and the hurt reaction (`[clip_hurt]`) re-use this idle as their sword-arm pose; the roll (`[clip_roll]`) only holds the left arm and the sword is on the back during it.

**Sword cuts** (`sw_cut1`, `sw_cut2`, `sw_cut3` = `[move_sword_cut1..3]`), a 3-hit combo, all on one plane (blade `y` stays between about 0.0 and 0.5, i.e. horizontal):
- Cut 1: forehand, right to left. Coil right (t 0.10 to 0.14), sweep 0.165 to 0.265 (blade goes from `(0.97,0.22,-0.08)` through straight ahead `(0,0.06,1)` to `(-0.97,0.06,-0.17)`), follow-through on the left. Ends at 0.45 s.
- Cut 2: backhand, left to right, starts on cut 1's follow-through pose. Sweep 0.155 to 0.26. Ends at 0.45 s.
- Cut 3: heavy finisher, a wide cleave right to left with a leap (the game moves the hero 0.85 m forward from state time 0.10 to 0.22 s). Coil held as a telegraph, sweep 0.19 to 0.31. Ends at 0.60 s.
- Each cut's **first key is the previous cut's chain pose** (the pose at the moment the next click can chain), so 1 to 2 to 3 flows with no dip. Cut 1 starts from the combat idle. Cut 3 ends back at the idle. Keep this chain structure, or state clearly how your new structure joins.
- Current timing table from `config/assets.cfg` (seconds into each clip): 

| clip | impact | chain | move_cancel | end | hit_start..hit_end (measured) | measured reach | measured arc |
|---|---|---|---|---|---|---|---|
| sw_cut1 | 0.20 | 0.30 | 0.40 | 0.45 | 0.15 to 0.267 | 0.81 m | 190 deg |
| sw_cut2 | 0.20 | 0.30 | 0.40 | 0.45 | 0.142 to 0.267 | 0.81 m | 178 deg |
| sw_cut3 | 0.25 | 0.44 | 0.54 | 0.60 | 0.175 to 0.317 | 0.80 m | 188 deg |

**Shield Counter** (`[move_counter]`, ends at 0.45 s). Starts right after a block. Current keys (shield forward at chest height, left shoulder leads, right hand low and out of the way):
```
{"t":0.0,  "shield":Vector3(0,0.54,0.25),"face":Vector3(0,0.08,1),"lelbow":Vector3(-0.9,-0.4,-0.1),"hand":Vector3(0.26,0.48,0.09),"blade":Vector3(0.77,0.31,0.56),"edge":Vector3(-0.59,0,0.81),"twist":-14.0,"drop":0.04,"lean":6.0},
{"t":0.082,"ease":"out","shield":Vector3(-0.05,0.50,0.20),"face":Vector3(-0.22,0.2,1),"twist":5.0,"lean":-6.0,"drop":0.09,"hand":Vector3(0.27,0.41,0.13),"blade":Vector3(0.9,0.20,0.36)},
{"t":0.135,"ease":"in","shield":Vector3(-0.04,0.49,0.28),"face":Vector3(-0.1,-0.02,1),"twist":-19.0,"lean":8.0,"drop":0.055,"hand":Vector3(0.29,0.45,0.04),"blade":Vector3(0.99,0.13,0.07)},
{"t":0.18, "shield":Vector3(-0.01,0.54,0.39),"face":Vector3(0,0.06,1),"twist":-39.0,"lean":18.0,"drop":0.028,"hand":Vector3(0.26,0.49,-0.05),"blade":Vector3(0.86,0.2,-0.46),"edge":Vector3(0.45,0,0.88)},
{"t":0.236,"ease":"out","shield":Vector3(-0.02,0.57,0.39),"face":Vector3(0,0.16,1),"twist":-43.0,"lean":16.0,"drop":0.014},
{"t":0.335,"shield":Vector3(-0.05,0.55,0.26),"twist":-22.0,"lean":6.0,"drop":0.05,"hand":Vector3(0.29,0.46,0.08),"blade":Vector3(0.92,0.15,0.32),"edge":Vector3(-0.35,0,0.94)},
{"t":0.45, "hand":"idle","blade":"idle","edge":"idle","shield":"idle","face":"idle","twist":"idle","drop":"idle","lean":"idle","lelbow":"idle"}
```
with `feet=[` steps in at 0.09 to 0.163 and back by 0.45 `]`. Gameplay: the shield strike lands at **t = 0.18 s** (`impact`), the game pushes the hero 0.35 m forward from 0.0 to 0.14 s, the strike hits everything within 1.85 m in a 105-degree arc in front, and the move can be cancelled into a roll after 0.28 s, into block or attack after 0.34 s, and into walking after 0.38 s. Total length 0.45 s.

**Crescent** (`[move_crescent]`, ends at 0.6944 s). A planted, low-to-high sword draw that releases a ranged energy wave. Gameplay: the wave is released at **t = 0.279 s** (`impact`) when the blade crosses forward; before the release the player can roll to cancel; after release, the move can be cancelled into a roll after 0.36 s, into block or attack after 0.44 s, into walking after 0.51 s. Current keys are in `config/hero_moves.cfg` (`[move_crescent]`, 11 keys plus a `feet` list).

**How the sword and hand fit together** (so you can reason about the grip): the sword is attached to the `RightHand` bone with `offset_position=Vector3(-0.038, 0.055, -0.025)` and `offset_rotation_deg=Vector3(0, 90, 90)` (the grip runs across the palm, the blade leaves past the thumb); the model's open hands are closed over the grip by `hand_curl` (`"RightHand": {"knuckle": 0.055, "palm": -1, "grip": 0.032, "fist": 0.012}`). The pose tool turns the hand so the real blade points along each key's `blade` and its edge along `edge`. So the grip you see is decided by **where the hand is placed (`hand`), where the blade points (`blade`), and the elbow and body keys**, and, if truly needed, by those `[prop_sword]` offsets.

## Constraints (do not break these)

- **Bone names** (for anything you mention by name): `Hips`, `Spine`, `Spine02`, `neck`, `Head`, `RightShoulder`, `RightArm`, `RightForeArm`, `RightHand`, `LeftShoulder`, `LeftArm`, `LeftForeArm`, `LeftHand`, `RightUpLeg`, `RightLeg`, `RightFoot`, `LeftUpLeg`, `LeftLeg`, `LeftFoot`. The tool places hands and the shield through the fields above; you do not write per-bone rotations.
- **Frame timing that gameplay depends on.** The game reads `impact`, `chain`, `move_cancel` and `end` for each clip. For the three cuts, **the blade must cross the front (the centre of the strike, where the target is) at the clip's `impact` time**, plus or minus 0.03 s, and a cut must not be shorter than 0.40 s from the click to its end (the automated tests check that the impact is between 0.15 and 0.30 s after the click and the cut lasts at least 0.40 s). If you change a clip's length or its impact/chain/move_cancel, say so explicitly with the new numbers and keep `impact < chain <= move_cancel <= end`. Counter must still strike at 0.18 s and Crescent must still release at 0.279 s unless you give new values with a reason; keep the lengths (0.45 s, 0.6944 s) unless you give new values. The last key of each move is at its `end` time and returns to `"idle"`.
- **The hit window must still overlap the target.** The enemy is a 1.1 m tall cultist; a cut hits when the real blade (a 0.40 m segment) sweeps through its body. Keep the blade tip passing through roughly 0.3 to 0.9 m height in front of the hero at the hit moment, and reach about 0.8 m from the hero's centre (the automated tests check a body just inside the swing's reach is hit, and a body just past it is missed). A diagonal or overhead cut is fine; a cut that only passes above head height or below the knees is not.
- **The game's lunge moves the hero.** The hero is pushed forward by the game (cut 1 and 2: 0.25 m and 0.30 m from 0.07 s to 0.17 s of the move; cut 3: 0.85 m from 0.10 s to 0.22 s). Do not use `step` in cuts. Foot steps go in the `feet` lists and should match that lunge.
- **Chibi proportions.** The head is huge and the arms are short (reach 0.27 m). Hands in front of the body below 0.62 m high; no pose where the forearm or blade passes through the head or the torso (the tool warns when they come within a few centimetres). Do not try to give the hero realistic human arm length: a raised sword that goes over the head must still clear it.
- **The shield** (left hand) must not be hit by the blade (5 cm clearance, see above). When the move needs the shield out of the way, tuck it across the chest or swing it down to the left hip facing out, as the current cuts do. The shield is only held when the hero has it equipped; do not make a cut rely on the shield's position for its look.
- **Smoothness.** No pop: consecutive keys no more than about 50 degrees of blade turn apart on a sweep, a move starts exactly on the pose the previous move ended on (the combat idle's first key, or a cut's chain pose), and ends on `"idle"`.
- **Do not change** files other than the ones listed in the output format, and do not rename move sections: the game looks them up by name (`move_sword_cut1`, `move_sword_cut2`, `move_sword_cut3`, `move_counter`, `move_crescent`, `move_combat_idle`).

## Output format

Reply with these three files (as separate code blocks or attachments, each clearly named). Write them in `C:\AI PROJECTS 2027\ChibiValley\Deliverables\astra\01-sword-and-special-anims\` (or, if you cannot write files, give them in chat under those names and the user will save them there).

1. **`moves_patch.cfg`**: the **complete replacement sections**, in exactly the `config/hero_moves.cfg` syntax, for every move you change, each preceded by a `;` comment saying what it is. Include the full `keys=[ ... ]` list **and** the full `feet=[ ... ]` list for each (never "unchanged" or "as before": a section is replaced whole). Do not include moves you do not change. Order: `[move_combat_idle]` (if you change it), `[move_sword_cut1]`, `[move_sword_cut2]`, `[move_sword_cut3]`, `[move_counter]`, `[move_crescent]`. Vectors as `Vector3(x, y, z)`, times in seconds with at most 3 decimals, one key per line, valid for the existing parser (copy the style of the current file). If the new combat idle changes the guard pose, also state what the shield block (`[move_shield_block]`) and `[clip_hurt]` need, and include replacements for them if their keys must change (`[clip_hurt]` takes its arm pose from the idle automatically, so it may need nothing).
2. **`assets_patch.md`**: only if something outside `hero_moves.cfg` must change. For each change give the file, the section, the exact old line and the exact new line (the clip timing table in `config/assets.cfg`: `impact`, `chain`, `move_cancel`, `end` for `sw_cut1`, `sw_cut2`, `sw_cut3`, `counter`, `crescent`; and, only if the grip cannot be fixed by the hand's pose alone, `offset_position` / `offset_rotation_deg` of `[prop_sword]`). Leave out the measured fields (`hit_start`, `hit_end`, `reach`, `arc_deg`, `arc_center_deg`, `reach_angle_deg`, `height`, `sweep`): the game's measuring tool regenerates them. If nothing outside `hero_moves.cfg` changes, write "No changes" in this file.
3. **`rationale.md`**: for each move you changed, a short **before/after reason**: what looked wrong before (in plain words), what the new version does and why it reads better (for example "raise to above the head by t=0.10, strike diagonal down-left through the target at t=0.20, follow-through low"), and a **beat table**: time, what the body and blade are doing, and which frame is the hit or the release. For the grip also say how the new hand placement differs from the old and what the new idle looks like from the side. List anything you were unsure of, any rule above you had to bend and why, and which keys the person reviewing should look at first in the game. Keep it short: this is for review, not a design essay.

Check your own work before you answer: every section ends on `"idle"` fields at its `end` time; each cut's `impact` time has the blade crossing the front; no consecutive keys turn the blade more than about 50 degrees; no hand in front of the body above 0.62 m; each section's first key matches the previous move's last pose or the combat idle.

## What happens next (for information)

A Claude Code session will paste your sections into `config/hero_moves.cfg`, run the pose tool (`--bake-moves`) to bake them, re-measure the hit windows (`--measure-hits`), look at close-up frames, run the automated tests, and open a pull request for review. If the result is wrong or ugly, you will get a short follow-up brief naming exactly what to change.
