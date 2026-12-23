# Hakuyō · 40a · Driftwood

[Open the local gallery](gallery.html) to compare Castaway on and off. Each portrait opens at full resolution. Select a class, action and camera under Attack frames, then switch Castaway for the same three poses.

This is an isolated visual handoff for **Weapon, Secondary, Helmet, Armor, Gloves, Boots**. Armor covers the whole outfit including trousers. The five proposed item identifiers below are for wiring. No stats, prices, unlocks, rewards or save schema were changed.

| Item | Slot | In-game files and appearance |
| --- | --- | --- |
| `driftwood_guard` | Guardian Armor | `items/guardian_armor.png` plus `guard_pad_l.glb` and `guard_pad_r.glb`. Segmented leather, stitched cross strap, iron buckle and strapped knee plates. |
| `driftwood_greaves` | Guardian Boots | `items/guardian_boots.png`. Iron toes, shin faces and broad leather cuffs. |
| `driftwood_skirmisher` | Duelist Armor | `items/duelist_armor.png`. Slate-indigo wrap, narrow cloth edging, knotted sword belt and short leather sleeve bindings. |
| `driftwood_wraps` | Duelist Boots | `items/duelist_boots.png`. Low leather shoes with crossed bindings and small iron fasteners. |
| `castaway` | Wardrobe → Outfit, shared | Reuse the exact albedo already on the Ward, including ivory tunic, belt, blue trousers, brown boots and red scarf. The helper stores the original texture reference. |

The T1 palette follows Pack 39's Weathered Pike, Weathered Kite and Plain Twin Blades. All finishes are matte. The scarf, hair and eyes remain the character's main color accents. No permanent glow, elemental effects or gold trim.

## Files and hookup

**Keep the live hero as the only skinned body.** The seven files in `looks/` are portable GLB inspection copies. `castaway.glb` is byte-identical to the source hero. Each class has an `_armor` preview with original boots, a `_boots` preview with the original suit, and a `_set` preview with both layers baked. Those seven show the skinned body only. The two rigid Guardian shoulders live separately in `items/` and appear in the Godot gallery. Loading another body on top of the hero would duplicate geometry. The original model's attribution in `assets/SOURCES.md` still applies.

1. Copy the four PNGs and [driftwood.gd](items/driftwood.gd) from `items/` into `res://kit/`. Keep lossless RGBA at 1024². Copy each pad to `res://assets/props/<stem>/<stem>.glb`, for example `res://assets/props/guard_pad_l/guard_pad_l.glb`. Import in Godot 4.8 with the same scene defaults as the other props. Retain new import metadata when integrating.
2. Hold one helper per hero. Bind once after `scripts/actors/character_visual.gd` has finished `_apply_toon()` and `_curl_hands()`. Pass the same `visual` reference used by `scripts/actors/hero.gd`. Route the current role and the two independent equipment flags from the inventory whenever the class or loadout changes.
3. The helper supplies a one-item wardrobe for the demo. The inventory owner should persist the equipped Outfit ID and the wardrobe unlock, leaving the underlying gear IDs equipped. Keep Weapon, Secondary and Helmet independent. If a future Gloves layer is added, compose it under the same Outfit override. No bag space or combat modifiers are consumed by Castaway.
4. Call `clear()` before releasing the helper while the visual still exists. It disconnects the hinge update, unregisters meshes, hides and queues the two anchors for deletion and restores the original albedo.

```gdscript
var outfit_view := preload("res://kit/driftwood.gd").new()

# Once, after the hero visual is ready
outfit_view.bind(hero.visual)
outfit_view.set_gear(&"guardian", true, true) # Armor, Boots
outfit_view.equip_castaway()                  # removes it from the wardrobe list
outfit_view.set_gear(&"duelist", true, false) # example of changes beneath the cosmetic
outfit_view.unequip_outfit()                  # returns it once, shows current gear
# On teardown, before freeing the hero
outfit_view.clear()
```

The helper targets the current hero's single skinned surface via `_hand_meshes[0][0]` and its toon override on surface 0. Both patches use distinct RGBA masks on the original UVs. `Image.blend_rect()` runs only for changed visible gear. The composite reuses one mipmapped ImageTexture. Castaway restores the base texture by reference and removes the pads. Discard and rebind the helper if a new hero model is instantiated.

The mirrored pads mount to `LeftShoulder` and `RightShoulder` with `BoneAttachment3D`. Their local pivots use the actual inverse bind and the hero's scale. A short hinge driven by elbow height retracts the pad as the arm lifts, especially on Guardian's Roar. Only the two prop transforms update with the skeleton. The hidden inner lip seats in the sleeve. `_apply_toon()` registers the meshes with `_geoms`. Flash, dissolve, OTS screen door and Quickening are copied from the body at mount, including mid-buff swaps.

## Cost and provenance

**Meshy spend was 0 credits.** No generation or texturing jobs were submitted. The approved cloth workflow requires pixel alignment to the hero atlas. The only rigid shape is a matched pair of small leather guards with a specific hinge, curved rim and saddle. Building those directly from measured shoulder motion gave exact control over fit and the budget. All new textures and shapes were authored locally.

| Loaded piece | Triangles | Vertices | Texture | Bones | Materials |
| --- | ---: | ---: | --- | ---: | ---: |
| Existing hero including any cloth / boot combination | 12,000 | 10,369 | 1 × 1024² active | 24 | 1 |
| Each closed shoulder pad | 480 | 273 | 1 × 256² embedded | 0 | 1 |

The pair adds 960 triangles, under the 1,100 T1 attachment allowance. Guardian totals 12,960 before weapons and outlines. Duelist and Castaway stay at 12,000. The two pads add two Low draws, four with the Medium outline. Outfit and boot layers add none. Each closed pad uses smooth normals and a rolled edge, with a 62 mm top-to-base construction depth. The authoring check paired every geometric edge with its reverse.

## Verification

The final isolated fixture used [main 651d1e8](https://github.com/Mawayer/Hakuyo/tree/651d1e844e0258eb1980a980f063270442057b3f), with 361 source files verified against GitHub blob IDs. The earlier 718d64d hero mesh, skin, texture and moves were unchanged. The final pass includes the newer Quickening shader. Pack 39 T1 weapon paths were injected into the copied scene in memory. Runs used the isolated `tools/godot.ps1` wrapper and shared exclusive Godot lock. The live project was left untouched.

- The GLB check compared all 3,222 non-image buffer views per look, the skin, accessors and all 44 embedded animations with the source. The 24-bone rig and `moves.res` stay unchanged. The body texture readbacks for base, Armor, Boots and both matched the expected pixels for both classes.
- The renderer audit exercised all five curled-hand meshes, state changes under the cosmetic, repeated equip and unequip, shader parameters, pad registration and cleanup. **4,196 checks passed, with 1,993 pose samples across the two classes.**
- The actual baked animation tracks were sampled at 120 Hz. The gallery contains 276 gameplay crops from 1920 × 1080, three poses for each of 23 clips in ISO and OTS in both wardrobe states. The front and back plates use a separate portrait camera, a soft key light and hidden weapons for inspection. The attack crops use the game cameras with weapons drawn. [Sample frames](qa/action_frames.json) are in 60 Hz authoring units.
- Guardian coverage includes ready, run, block at 0.12 s, Step Back, all three thrusts, Shield Bash, Shieldquake, rush, impact and Roar at frame 30. Duelist coverage includes ready, run, roll, cuts 1/2/4, Crystal Flurry, leap, rush, impact and spin. The shoulder fit check also sampled calm idle, walk and run. Its upper shell envelope had no head or hand sample intrusions. The inside seat deliberately overlaps sleeve cloth. No obvious new clipping was visible in the reviewed game views. Live transition blends can produce additional poses outside the sample.
- The gallery uses local images only. Chrome checks exercised all four views, separate comparison toggles, 92 combinations of action, camera and cosmetic, and widths from 320 to 1920 px.

### Performance

`tools/perf/model_report.gd` found zero models over budget. The copied stress harness extends `tools/perf/stress_test.gd` and equips each class with the corresponding T1 set. Intel UHD, GL Compatibility, 1080p, nine melee, one caster, one summoner, one boss and an extra maiden. Twelve seconds per quality after warmup.

| T1 set | Quality | Avg FPS | 1% low | Draws | Triangles |
| --- | --- | ---: | ---: | ---: | ---: |
| Guardian | Low | 145.3 | 74.0 | 140 | 126,606 |
| Duelist | Low | 101.1 | 45.0 | 138 | 125,131 |
| Guardian | Medium | 72.9 | 45.8 | 157 | 251,275 |
| Duelist | Medium | 66.0 | 34.0 | 156 | 248,735 |

Both Low averages and geometry counts meet the specified targets. Duelist dipped below 60 FPS in the slowest 1% of Low frames. Both Medium runs exceeded 150 draws and 150k triangles. These are Low limits. [Verification output](qa/verification.txt) includes the final measurement lines.

These short runs measure the entire scene. The Low target is 60 FPS, fewer than 150 draws and fewer than 150k triangles. Frame-time variation and the Medium outline pass are visible in the results. An early Duelist benchmark reported resources retained on exit. The final harness clears the helper and waits two frames before shutdown. Both final processes returned 0 with no resource warnings in their captured console output.

The portable ZIP contains the runtime inputs, review GLBs, gallery, stills, sample manifest, verification summary and notes. The local `source/`, `stage/` and remaining `qa/` files are authoring and test infrastructure. Keep them outside the game import.

This handoff demonstrates the appearance and wardrobe transitions on copies. Inventory UI, persistent saves, live game integration and full-project autotests belong to the integration pass.

