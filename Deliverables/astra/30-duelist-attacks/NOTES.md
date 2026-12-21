# Astra 30 · Duelist attack review

**Read [STATUS.md](STATUS.md) first.** Use [refined.cfg](preview/refined.cfg) and [refined.res](preview/refined.res). Play.bat now points to the corrected library. The last launcher switch has not had its own launch retest. The corrected library was rendered in the 35 ms blend test. The earlier combo comparison and first-pass patch are retained for diagnosis only. The standalone skill comparisons are unchanged.

**Handoff status** — Review copy, no game files changed. Test the motion here before integrating. The eight-clip library is never a replacement for the game's shared moves.res. See STATUS.md for the most recent checks and the recommended subset.

## Inspect both versions

Launch preview/Play.bat on the project PC. It imports the isolated project through the shared Godot wrapper. Close other Godot sessions first. Left uses the current GitHub main AnimationLibrary. Right plays the alternate poses. The same 1.2 m class rig, twin 80% sword scale and camera pitch are used for both. Labels count 60 Hz source frames. The viewer starts at half speed. Inspect the body motion without gameplay trails or hit-stop.

- A plays all four linked cuts. 1 through 4 isolate the wind-up, contact and recovery of each.
- Q plays Crystal Flurry. F starts at frame 5. E shows Passing Cut, T ends travel at frame 13, Y demonstrates E into fast Q. R shows Blade Spiral.
- V cycles four angles. Z switches to gameplay zoom. Space pauses, arrows step, S cycles playback speed, Esc exits. E travel is compressed at close zoom. This viewer samples individual clips directly. Live blends, collisions, targeting and damage belong to the real controller.
- gallery/index.html compares motion and links to the archived pack 10 GIFs. The archived combo is faster and its E includes an airborne turn. The newer VFX copies in packs 20 and 29 share pack 10's animation file hash. The current game instead uses a grounded Passing Cut. Main's attack times take priority.

## Action sheet

| Clip | End at 60 Hz | Contact or release | Direction |
|---|---:|---|---|
| twin_cut1 | 19.2 | 9 right | High shoulder draw, left step and descending cut into a low finish |
| twin_cut2 | 18 | 8 left | Low horizontal return, wider plant and opposite blade raised |
| twin_cut3 | 20.4 | 10 right | Load at the hip, extend the legs and lift the cut, then open the arms |
| twin_cut4 | 27.6 | 13 both, one event | Staggered heights, longer foot plant and scissor close, separate before recovery |
| twin_cross | 66 | 7, 12, 17, 22, 27, 32, 37, 42, 47, 51, 56 | Alternate rising and falling phrases, planted feet, outward fan. Fast entry skips only frames 0–4 |
| twin_rush | 23 max | None | Load through frame 7, opposing hands below the shoulders during acceleration |
| twin_impact | 21 | 8 right after transition | Plant, lift into a descending cut, brake with trailing arm open |
| twin_spin | 47 | 11 release | Sink into a low coil. The swords exchange height through one grounded turn. Settle into a low exit |

Source files checked on Mawayer/Hakuyo main include config/hero_moves/duelist.cfg, shared.cfg, config/assets.cfg, tools/pose_baker.gd, scripts/actors/hero.gd and character_visual.gd. The main moves.res blob is 5832298ba30a4cec3652a80ecbeb21d34680342f. The local pack 10 hero.glb, sword.glb and buckler.glb match the GitHub blob hashes. Original geometry and textures are unchanged. No provider generation, external assets or Blender edits.

## Integration checks for Claude

1. Copy only the approved whole sections into config/hero_moves/duelist.cfg on an integration branch. Keep twin_ready, twin_run and shared sections unchanged. Keep controller clocks and event counts unchanged.
2. Rebuild with `run_game.bat -- --bake-moves`, run `run_game.bat -- --measure-hits`, inspect the event table manually and run `run_game.bat -- --bake-moves --check-only`. Run the team's full autotests. An isolated eight-clip bake cannot establish game behavior.
3. Verify buffered attacks at F16, F15 and F17, plus each isolated return to guard. Watch the left cuff between cuts two and three. Ensure one target per basic.
4. Test Q from rest, immediately after hit four and after E. Count ten alternating contacts and one fan. Run E into an early target, empty lane and wall. Require no travel damage and one impact window. Check R hits around the character and respects cover. Review rooted feet, handoff blends, grip contacts and blade clearance with live effects at both zooms.

## Evidence boundaries

The copied pose fixture in preview/audit.gd uses Godot 4.8 and the existing rig. The rebake against main is close but not byte-identical. Preview/verify.gd checks lengths, bindings, finite transforms, event seeks and eight transitions. The first verifier incorrectly required an already-ended animation to remain playing. The corrected verifier checks assignment at the endpoint and playback before it. Raw pose gaps are logged separately and are not blended angular speeds.

The triangle checks sample the skinned mesh every 1/120 s including fractional endpoints. The exposed blade starts at 22% of the tip displacement. A distance of 6 mm means at least 6 mm. Hilt, cuff, skin or clothing contact is a separate concern. The earlier full-sword tests flagged grip and sleeve overlap in both versions. No claim of a completely contact-free grip or collision-free runtime blends. No live-game autotest, controller, damage, multiplayer or performance run was made in this art-only pass.
