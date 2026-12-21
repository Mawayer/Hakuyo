# 34 · Duelist & Guardian motion review

**Review build. Hold both R replacements for a merged-main recheck.** [PR 67](https://github.com/Mawayer/Hakuyo/pull/67) was open at the last check. Reference tuning head `ef13247`, pre-merge main `d580ebe`. This directory is a standalone proposal. No gameplay or project edits.

## Try it

Open [the gallery](gallery.html) or [launch the isolated Nave](stage/Play.bat) on this PC. The launcher imports its own copy, waits on the shared Godot lock and uses the copied tools/godot.ps1. It needs the team's existing lock file and Godot 4.8. Leave the other Godot session alone if it waits.

- Press **6** for the four cuts, **8** for Passing Cut, **9** for Spiral or **4** for Roar. These are preview keys. In game the skills remain E, Duelist R and Guardian R.
- **S** toggles quarter speed, **F** toggles effects, **R** replays, **Space** pauses, arrows step, **Z** changes zoom, **Esc** quits. The effects-off grip and plant takes give a second camera angle.
- **Q/W** show crowded rehearsals. **F3** selects Echoing Toll, **H** switches the rehearsal HUD. The fixed measurement arrangement is in `stage/capture.gd` and the two fight GIF pairs. The interactive keys start at the default staging.
- Review cut 4 frame by frame with effects off. Then watch the change of hands in E, two planted turns, and the pike butt during the inhale. The rendered crowd and number overlays are demonstrations. No live damage, pathfinding or player input was simulated.

## Claude handoff

1. Use [moves_patch.cfg](moves_patch.cfg) as section replacements. Split copies [Duelist](clips/duelist_patch.cfg) and [Guardian](clips/guardian_patch.cfg) go to config/hero_moves/duelist.cfg and guardian.cfg respectively. Replace the eight same-name sections exactly once. Preserve all other sections, including Crystal Flurry, locomotion, ready and Guardian attacks.
2. [Frostleaf twin grip](clips/frostleaf_dual.glb) is a **Duelist-only** version of the shared sword. Bind it to the drawn twin pair in CharacterVisual.fit_twins before duplicating the offhand. Keep the original sword for other loadouts and stowed appearances. Keep offset_position R (-0.038, 0.055, -0.025) m and L (+0.0342, 0.055, -0.025) m in hand space, local Euler (0,90,90) degrees, size 0.62 × 0.8 = 0.496, both existing 32 mm twin finger curls. This preserves the actual grip axes. The short tapered ends terminate inside the closed hands. The grips flare under the thumb, with compact guards. Tip Y stays 0.83 in model space, pivot and blade_from stay unchanged. Check Flurry, locomotion, equipment changes and single-sword use at integration.
3. [Duelist library](clips/duelist.res) and [Roar library](clips/knight_roar.res) are isolated Godot 4.8 AnimationLibrary resources. Use the cfg as source. Do **not** replace the game's full moves.res with either subset. Check the latest merged hero.gd, assets.cfg, both class configs and runtime overrides before re-baking. Re-bake the complete hero library in the integration worktree via the team's locked runner, run `--measure-hits`, review timing diffs and run the class, Shiori, core and visual tests. Preserve the hand-authored contact schedule. Recheck the actual blade sockets and hurt targets at game speed.
4. Connect E's two ticks in the Duelist branch that calls _rush_slash. Current main fires once on local F8. Advance an event index through F5 and F13 exactly once per threshold crossing, even on a long frame. Draw the left trail first and right trail second. Arm fast Q and allow cancellation only after processing strike two. Do not accidentally apply the entire former damage and knockback twice. Claude owns damage distribution. Keep collision, target-edge stop, facing and cover.
5. In _tick_spin, give each turn its own struck set and the same full 1.86 m range. Resolve outstanding first-turn contacts before clearing. Avoid first-pass knockback depriving edge targets of hit two. Test moving enemies, knockback at the outer edge, blocked rays, a late arrival and no duplicates. Keep both hits for every eligible enemy in reach. Use _fire_roar's real cast radius for the target query and every visual layer. Make all living in-range enemies face the Guardian. PR 67's face_actor handling skips an attacking actor. Check that case and the Warden with Claude before sign-off. Never swing an already committed enemy telegraph invisibly.

## Contact sheet · 60 fps, frame zero is clip start

| Section without move_ | End F | Contact | Read |
|---|---:|---|---|
| twin_cut1 | 19.2 | R F9 / 150 ms | Raised right shoulder, diagonal down, left hand loads |
| twin_cut2 | 18 | L F8 / 133 ms | Left high return, hips turn through |
| twin_cut3 | 20.4 | R F10 / 167 ms | Steeper overhead chop, compress at the knees |
| twin_cut4 | 27.6 | R and L F13 / 217 ms, one basic event | Two descending paths, right passes above left, low weighted finish |
| twin_rush | 23 max | none | Low trailing blades and an outside lane for each fist. Travel can end early |
| twin_impact | 21 | L F5 / 83 ms, R F13 / 217 ms | Left scoops up, right drops through. Two damage events required |
| twin_spin | 68 | F11 through F32.16, then F32.16 through F53.16 | One swept hit per victim per turn. No lift |
| knight_roar | 60 | F17 plant only, **F30 / 500 ms** damage, shout, taunt and turn | Hold breath, open chest, shield crests F33, release pike after F51 |

Combo chain frames F16, F15 and F17 make the uninterrupted preview contacts **9, 24, 41, 61**. With full travel the E take contacts on **28 and 36**. Always count those two local E events from the switch to twin_impact. A shorter rush advances both. The Q fast entry is still F5 in the existing clip.

Spiral's fractional boundaries reflect 0.536 s and 0.886 s. The first whole ticks at or beyond them are F33 and F54. A static zero-radius point directly forward is reached at **F18 and F39** under the PR's 1.83 rad start offset. The frame varies with bearing, target size and physics tick. Do not add two simultaneous global pulses on top of the sweep. The release and both full-turn deadlines belong in the timing review. The second turn opens the arms, accelerates through the middle and brakes more deeply. Range is invariant.

## Effects for integration

All dimensions in metres. Pool the strips, sparks and chips into shared batches. Keep the actual radius separate from the width of the painted trail.

| Move and frame | Spawn, size and colour | Lifetime |
|---|---|---|
| Spiral F11 | Fixed floor outline, outer radius 1.86, width .019, cyan #63EDFF. Two 34-segment blade ribbons, 1.54 visual radius, .066 width, 139° sweep per ribbon. Cyan to blue #3895FF with a .023 silver #E4F7FF lip | Outline fades F53–61. First ribbons through F32.16 |
| Spiral F32.16 | Open the pair to 1.86 visual radius, .143 width and 179° per ribbon. Lift centre from .38 to .49. Add 21 pale crystal flecks about .08 wide, rising .49 | Second pass to F53.16, dissipate by F61 |
| Spiral F49 | 19 cyan chips from waist height, span 1.78, rise .36 | 12 frames |
| Roar F17 | Start 30 thin .084 silver wisps, pike glint and pale gold shield accent #FFD175. Fallen Knight behind the shoulders at .38 back, halo about 1.23 × 1.51. White-silver armour #E4F7FF, restrained warm rim | Spirit crest around F31, gone about F51. Wisps gone by F49 |
| Roar F30 | Mark the real outer edge immediately with a .025 silver line. Sweep from .08 to **cast radius** over ~14 frames. Outer silver band .057, gold thread .037, soft .169 underglow. A 64-segment standing edge rises to about .49 then collapses. 45 silver wisps .135 long travel on the rim | Full radius by F45. Fade out by F57 |
| Roar F30 and F34 | Two paired voice arcs, silver, centred .9 above the floor. Expand .19 to about 1.13 | ~14 frames each |

**Range discrepancy.** The inspected guardian.cfg has pose sections and no Roar range field. Both main's _fire_roar and PR 67 use `float(flow.roar_radius)`. The observed default is 6.0 m. [range.json](stage/range.json) carries that observed value for the standalone stage. No fixed 6 m geometry. Pass the actual runtime reach to start_roar if a tuning override or new config supplies a different number. The visible travel of the wave does not defer the damage at F30.

## QA · isolated Godot 4.8 GL Compatibility

The table reports separate maxima of the whole rendered view. Hardware was Intel UHD Graphics, game camera pitch −30°, yaw 45°. Each pass covers F0–186, one rendered sample per nominal 60 Hz frame, at each orthographic size. [748 frame counters](stage/fight.csv) and [renderer log](proof/cost.txt). Peak draw count was at F57 and peak primitives at F62 of the rehearsal clock.

| Nave rehearsal | Camera size | Max draws / 150 | Max primitives / 120,000 |
|---|---:|---:|---:|
| [Roar + Echoing Toll](media/roar-peak-9.400.jpg) | 9.4 | 49 | 103,196 |
| [Roar + Echoing Toll](media/roar-peak-8.272.jpg) | 8.272 | 46 | 97,882 |
| [Spiral + Echoing Toll](media/spiral-peak-9.400.jpg) | 9.4 | 48 | 99,870 |
| [Spiral + Echoing Toll](media/spiral-peak-8.272.jpg) | 8.272 | 45 | 94,550 |

This rehearsal uses a copy of pack 29's Nave with the Warden, seven R5 actors arranged 1.83 m from the hero, Shiori, contact shadows, attack effects, a simulated HUD and floating numbers. All seven turn inward in the Roar preview. The Warden continues his committed telegraph. The boss track remains pack 29's stand-in clock to overlap the effects. The numbers intentionally exercise HUD load. They do not verify damage. No claim for other encounters or production rendering. The peak leaves 16,804 primitives and 101 draws.

### Geometry and motion checks

- [Duelist](D/check.csv) covers 403 poses at 120 Hz including exact clip ends. Skinned triangle tests compare each mounted sword against the body, the exposed blade against its own arm, the fitting against the same-side forearm, and sword against sword. Excludes deliberate finger contact using skin weights. All seven motions reached the 6 mm lower bound, the cap of the near-surface test. No detected crossings. [Summary](proof/clearance.txt). Lowest sword clearance to floor was 94.42 mm in cut 3. These are sampled checks, not a continuous collision guarantee.
- [Eight actual AnimationPlayer blends](proof/verify.txt) and [80 additional clearance poses](D/blends.csv) cover cuts 1→2, 2→3, 3→4 at 35 ms, Rush F7/F13/F23 into the two-beat finish at 50 ms, cut 4 F24 and E F17 into existing Flurry F5 at 25 ms. All reached the same 6 mm cap. A rejected high left wind-up turned the forearm 177.54° between the raw cut 4 and Q poses. The measured worst step during that blend was 110.48° at 120 Hz. The revised asymmetric lift brings those numbers to 54.27° raw and 22.00° per 120 Hz step. Cut 2 F15 to cut 3 F0 is now 22.93° raw and 20.70° maximum blended step. Inspect the rendered blended combo around F31–34 in the gallery. The largest remaining local channel step in a clip is the moving left leg in twin_rush at F19, 44.83° at 60 Hz. Inspect that foot on live early contact and cancellation.
- [Tip and rotation measurements](proof/metrics.txt) show descending blades, 720° net pelvis rotation and no airborne phase. Lowest shoe skin stays about 10 mm below the ground plane throughout the spin, consistent with this rig's foot seating. Feet pivot with the body. [Static sweep check](proof/spiral-reach.csv) evaluated 360 bearings on six radii. All 1,800 clear point targets through 1.86 m got two contacts and the 360 points at 1.861 m got none. This reproduces the angular rule with no target padding, movement, cover or damage. Live _radial includes target hit radius and cover.
- [Roar clearance](proof/kite.csv) uses the delivered library, pike at 1.10, kite shield at .46 on LeftHand, offset (−.05,.02,0) m and Euler (0,−90,0). Across 121 samples, pike to body ≥5.56 mm, pike to cuff ≥3.01 mm, shield to head ≥20 mm, shield to body ≥10 mm and pike to shield ≥30 mm. The last three are capped lower bounds. Planted butt height F17–51 stays 0.52–1.57 mm above ground. [Direct library check](proof/shield_direct.txt). The copy retains the game's buckler-based solver reference during baking. Test the production shield binding again after import.
- [Normal and quarter-speed loops](media/) have a 420 ms pause between repeats. The close takes were captured at 60 Hz and the crowded takes at 30 Hz. The gallery steps through original JPEG captures. [File hashes](proof/sha256.txt) and [pack checks](proof/acceptance.txt) cover the handed-off files. D and G are offline bake fixtures. Stage is the standalone rehearsal. Source contains local generation history. Early fit logs and sample renders are iteration records. Only the current cfg, clips and explicitly linked checks above are handoff candidates.

### Shared grip regression check

[Shared clip samples](D/shared.csv) were taken from the copied main library. The unchanged twin_ready (183), twin_run (76) and twin_cross (133) contributed 392 more poses at 120 Hz. All reached the 6 mm test cap. Combined coverage is 875 sampled Duelist poses including blends. This check is specific to the new drawn Frostleaf pair. The sheathed mounts remain an integration check. [Gallery path test](proof/gallery.txt) exercised eight selections, speed changes and frame paths with a DOM stub. It did not simulate browser rendering.

### Remaining integration gate

After PR 67 actually merges, compare its main-branch versions of _tick_spin, _fire_roar, the class pose cfgs, the spin alias in assets.cfg, and any overrides against the table above. Repeat the two R measurements and re-render if any value moved. Verify live two-hit registration even at the edge, a moving group and blocked targets, live facing of every eligible monster, E's second damage event and timing, equipment transitions and class switches. The full game's re-bake, --measure-hits and gameplay tests remain integration work. No original files were edited.
