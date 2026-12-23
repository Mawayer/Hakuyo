# Hakuyō · Pack 39 · Coastal armory

[Browse the offline 3D gallery](gallery.html) · [Compare the 13 designs](armory.png) · [Raw model counts and SHA-256](qa/metrics.csv) · [Camera measurements](qa/cameras.csv)

This is a local art proposal. The 20 individual slot assets are in `models/`. The five extra `pairs/` GLBs display both drawn swords together for inspection. A pair display has two fixed blades and its own center. **Equip the individual hand assets on the two animated holders.** The gallery supports drag rotation in WebGL 2, three-angle sheets, actual camera crops and the stowed blades. Open it from disk with `views/` beside it.

## Progression proposal

Based on the supplied local `Deliverables/design/progression/plan.md`. The plan was outside the reviewed main snapshot. Names, art and T4 trial sources are proposals. Quest 2 is the class choice at Pine Shore Shrine. T2 awakens automatically during the first Bell Warden fight when the boss reaches 45% HP. The T2+ rolls are class-filtered alternatives in Tide Cave, with the plan's proposed rates. Reforging a rare weapon may retain its azure skin. Old Haru's T3 prices are for the weapon set or shield at level 7. No shop, drop table, VFX, skill, stat or combat change is included.

| Design and sheet | Tier | Proposed acquisition | Silhouette and finish | Slot file and variants |
|---|---|---|---|---|
| [Weathered Pike](sheets/p1_driftwood.png) | T1 | Quest 2 · Pine Shore Shrine | Ash haft, blunt lugs and a single leaf of weathered steel. | [p1_driftwood](models/p1_driftwood.glb) |
| [Dawnbell Pike](sheets/p2_dawnbell.png) | T2 | Bell Warden · 45% HP | Swept bronze wings frame a waisted point with a fine gold seam. | [p2_dawnbell](models/p2_dawnbell.glb) |
| [Tidecrest Pike](sheets/p3_tidecrest.png) | T2+ | Bell Warden · 8% Easy / 20% Hard | Two curling sea-steel tines cradle a blue central spear. | [p3_tidecrest](models/p3_tidecrest.glb) |
| [Shrine-Iron Pike](sheets/p4_shrine_iron.png) | T3 | Old Haru · Lv. 7 · 600 coins | A gate-shaped head binds two red half-moons to a gilded split blade. | [p4_shrine_iron](models/p4_shrine_iron.glb) |
| [Stormfork](sheets/p5_stormfork.png) | T4 | Chapter 2+ · storm shrine trial | Lightning forks flank a jagged indigo point with a lemon-gold spine. | [p5_stormfork](models/p5_stormfork.glb) |
| [Plain Twin Blades](sheets/s1_driftwood.png) | T1 | Quest 2 · Pine Shore Shrine | Flat guards, wrapped grips and compact double-edged steel. | [s1_driftwood](models/s1_driftwood.glb) · [hand](models/s1_driftwood_dual.glb) · [pair](pairs/s1_driftwood_pair.glb) |
| [First Light Twins](sheets/s2_first_light.png) | T2 | Bell Warden · 45% HP | Flared tips and upswept quillons carry a narrow gilt line. | [s2_first_light](models/s2_first_light.glb) · [hand](models/s2_first_light_dual.glb) · [pair](pairs/s2_first_light_pair.glb) |
| [Frostleaf Twin Blades](sheets/s3_frostleaf.png) | T2+ | Bell Warden · 8% Easy / 20% Hard | Widened leaf blades with white veins and swept ice-blue guards. | [s3_frostleaf](models/s3_frostleaf.glb) · [hand](models/s3_frostleaf_dual.glb) · [pair](pairs/s3_frostleaf_pair.glb) |
| [Shrine-Iron Twins](sheets/s4_shrine_iron.png) | T3 | Old Haru · Lv. 7 · 600 coins | Notched, broad choppers with broken seams of gold and red seals. | [s4_shrine_iron](models/s4_shrine_iron.glb) · [hand](models/s4_shrine_iron_dual.glb) · [pair](pairs/s4_shrine_iron_pair.glb) |
| [Cinder & Gale](sheets/s5_cinder.png) | T4 | Chapter 2+ · paired shrine trials | A fire-edged sawtooth blade in the right hand and a wind hook in the left. | [s5_cinder](models/s5_cinder.glb) · [hand](models/s5_cinder_dual.glb) · [pair](pairs/s5_cinder_pair.glb) · [Gale back](models/s5_gale.glb) · [Gale hand](models/s5_gale_dual.glb) |
| [Weathered Kite](sheets/k1_driftwood.png) | T1 | Quest 2 · Pine Shore Shrine | Steel rims a plain timber kite with a hammered round boss. | [k1_driftwood](models/k1_driftwood.glb) |
| [Dawnbell Kite](sheets/k2_dawnbell.png) | T2 | Bell Warden · 45% HP | Crowned shoulders and a silver-winged compass star on red trim. | [k2_dawnbell](models/k2_dawnbell.glb) |
| [Shrine-Iron Kite](sheets/k3_shrine_iron.png) | T3 | Old Haru · Lv. 7 · 400 coins | Three peaks, stepped edges and gilt feathers enclose an octagonal boss. | [k3_shrine_iron](models/k3_shrine_iron.glb) |

T1 keeps the field steel matte, with plain cord, timber and a few fasteners. The first awakening adds split wings and a fine gilt seam. The azure T2+ models reshape the steel into a trident and veined leaves. They have no elemental procs in Chapter 1. In Chapter 2+ their lineage can carry ice, with the later pair representing fire and wind and Stormfork representing lightning. T4 is a working label for that later content. These are opaque base-color textures, with no emissive material, particles or baked halo.

## Asset and runtime contract

Reviewed [Mawayer/Hakuyo main 718d64d](https://github.com/Mawayer/Hakuyo/tree/718d64d97bd2a878fbb8315d77a80077f960422b), including `assets/SOURCES.md`, `docs/PERF_BUDGET.md`, `config/assets.cfg`, `scripts/actors/character_visual.gd`, `scripts/actors/hero.gd`, `scripts/core/camera_rig.gd`, `tools/perf/model_report.gd` and `tools/perf/stress_test.gd`. The isolated test project used 330 files verified against GitHub blob IDs, including the current Hero, moves, toon shader, pike, buckler, both plain swords and both Frostleaf GLBs. The local files in `stage/` and generated cache are test infrastructure. The package ZIP excludes that duplicate project.

**File placement proposal.** Copy each selected slot model to `res://assets/props/<stem>/<stem>.glb`. This layout is recognized by the project budget scanner. Import in 4.8, preserving the extracted albedo and adjacent import metadata in the receiving worktree. The delivered GLBs are self-contained. The loader in `CharacterVisual._apply_toon()` gets albedo from the single standard material. Each uses one UV set and one embedded 512 × 512 RGB PNG with painted bevels, metal, wood grain and cloth. Individual color regions share an internal paint atlas. All slot models have an identity root, no bones and no animation. The inherited sizes and offsets are unchanged.

| Role | Section and field in assets.cfg | Local contract | What to do |
|---|---|---|---|
| Guardian pikes | `[prop_pike] model` | +Y is the point. Butt −0.330, tip +0.670, pivot at zero. Size 1.10. | Choose a `p*` model. Retain RightHand offset (−0.038, 0.055, −0.025), rotation (0,90,90), blade_from 0.55 and radius 0.06. Existing sheath follows Spine. |
| Guardian kites | `[prop_buckler] model` | +Z faces out. Height spans local X from −0.5 to +0.5, crown toward +X, point toward −X. Z bounds −0.030 to +0.174503. | Choose a `k*` model. Retain LeftHand offset (−0.05,0.02,0), rotation (0,−90,0) and size 0.36. The existing radius 0.19 approximates the face for sparks. The block arc is gameplay-owned. |
| Duelist back | `[prop_sword] model` | +Y tip +0.830, full pommel −0.170, pivot at zero. | Select the unsuffixed `s*` GLB. Keep size 0.62, blade_from 0.22, radius 0.05 and the existing hand transform. Use the full model for the hit measurement and crossed back slots. |
| Duelist hands | `[prop_sword] twin_model` | Same zero pivot and +0.830 tip. Grip ends at +0.066984, following `sword_dual.glb`. | Use the matching `_dual` GLB on each side. `fit_twins()` applies 0.8 once. The holder is 0.496 m per unit. Drawn geometry spans 0.37846 m, with its grip ending inside the fist. A full sword on the back spans 0.496 m. |
| Pair 5 only | Optional `model_left` and `twin_model_left` or a per-hand appearance table | Cinder belongs in the right hand and Gale in the left. | The current code duplicates one model. Supply `s5_gale` for the left back mount and `s5_gale_dual` under the left TwinLook. The defaults use Cinder. The camera harness proves this arrangement through in-memory swaps. Two additional keys alone have no effect until the loader reads them. |

In `scripts/actors/character_visual.gd`, resolve base models during `_attach_props()`, then distinguish the left duplicate in `fit_twins()` and its child in `_twin_look()`. The offhand stays on its existing shifted palm mount. When changing looks mid-session, update both back meshes and both cached TwinLook children before `set_weapon_drawn()` selects visibility. Keep existing `set_weapon()`, `_measure_blade()`, blade trails and collision data. The placement table is compatible with single-tier configuration for pairs 1–4. Runtime inventory selection and the mixed pair require the receiving session to bind the appearance. No direct changes to game code were made.

Example path set for the rare alternatives, applied to the matching existing fields only.

```ini
[prop_pike]
model="res://assets/props/p3_tidecrest/p3_tidecrest.glb"
[prop_buckler]
model="res://assets/props/k2_dawnbell/k2_dawnbell.glb"
[prop_sword]
model="res://assets/props/s3_frostleaf/s3_frostleaf.glb"
twin_model="res://assets/props/s3_frostleaf_dual/s3_frostleaf_dual.glb"
```

## Meshy provenance and prompts

**New Meshy prompts submitted in Pack 39: none. Credits spent: 0.** The repository requires chat approval for credit expenditure. With no approved spend and a no-questions brief, I used the project's Meshy-sourced originals as dimensional and style references. The Meshy lookup confirmed the existing pike job `01a25755-9820-70d9-9b34-905ca259471c`. The sword and shield task details come from the repository's asset ledger. The service did not return their full records. No source model was uploaded and no paid create, remesh, texture or refine ran. The game-dev CLI was unavailable.

These designs have newly authored polygon geometry, UVs and paint in [source/build.py](source/build.py). They do not embed source triangles or reuse the original textures. The source sword was Meshy image-to-3D from `references/sword.jpeg` (job `01a26bca-055c-779c-a709-6775407878be`). The historical buckler used jobs `01a26bd1-272d-7076-af7e-69da28938830` and `01a26bd1-aad0-71ad-a78d-1c47ed33e29f`. Its round shape provided the depth and attachment reference. These models use the requested pointed kite profile.

### Optional Meshy art briefs, unused

For a later alternative concept pass, combine this prefix with each line below. These strings record the art direction only.

> One isolated low-poly weapon prop for an original 2.5D coastal chibi RPG. Chunky readable silhouette, hand-painted facets, dark edge separation, single opaque albedo, small restrained fittings, centered straight grip, blade upright. No character, text, background, effects, bloom or display plinth. For shields use a centered back grip, a subtly domed face and a pointed kite outline. For twin blades generate one sword per job.

- **Weathered Pike** — Pike. Ash haft, blunt lugs and a single leaf of weathered steel.
- **Dawnbell Pike** — Pike. Swept bronze wings frame a waisted point with a fine gold seam.
- **Tidecrest Pike** — Pike. Two curling sea-steel tines cradle a blue central spear.
- **Shrine-Iron Pike** — Pike. A gate-shaped head binds two red half-moons to a gilded split blade.
- **Stormfork** — Pike. Lightning forks flank a jagged indigo point with a lemon-gold spine.
- **Plain Twin Blades** — Twin blades. Flat guards, wrapped grips and compact double-edged steel.
- **First Light Twins** — Twin blades. Flared tips and upswept quillons carry a narrow gilt line.
- **Frostleaf Twin Blades** — Twin blades. Widened leaf blades with white veins and swept ice-blue guards.
- **Shrine-Iron Twins** — Twin blades. Notched, broad choppers with broken seams of gold and red seals.
- **Cinder & Gale** — Twin blades. A fire-edged sawtooth blade in the right hand and a wind hook in the left.
- **Weathered Kite** — Kite shield. Steel rims a plain timber kite with a hammered round boss.
- **Dawnbell Kite** — Kite shield. Crowned shoulders and a silver-winged compass star on red trim.
- **Shrine-Iron Kite** — Kite shield. Three peaks, stepped edges and gilt feathers enclose an octagonal boss.

## Checks and limits

- [Model report](qa/report.log) ran against the 20 final slot assets in the isolated project. All passed. Counts span 320–1,152 triangles and 664–2,568 imported vertices per prop, below the 2,500 and 3,000 caps respectively. Each has a single surface, material and texture. Reported files including the extracted texture were 0.6–0.7 MB each. The five paired inspection GLBs were checked separately for structure and displayed in the gallery.
- [source/check.py](source/check.py) checked index bounds, winding against normals, finite vertex data, nonzero triangle area, UV bounds, texture decode, dimensions, byte equality to staged models and the matching back/hand albedo. Intersecting component shells, applied decorative foil and hidden inside faces are intentional game construction. These assets are for rasterized gameplay.
- The studio images in [sheets/](sheets/) are views of the imported meshes from Godot. The sword sheets show their full hilts. The browser's paired 3D models show the short grips as worn. Each merged inspection pair shares an atlas. For Cinder and Gale this uses the same paint cells with a shared grain pattern.
- The 1920 × 1080 game test ran the copied main scene, real skeleton, stance poses, equipment mounts, toon override and both CameraRig modes in Godot 4.8 stable GL Compatibility. Five Guardian loadouts and five Duelist loadouts produced 70 recorded slot checks, including the extra turned/block views and ten stowed sword checks. All tracked nodes were visible in the scene tree and their projected bounds were inside the viewport. The CSV reports AABB size in pixels and mesh span in metres. [Guardian ISO](qa/full_p4_shrine_iron_iso.png) · [Guardian OTS](qa/full_p4_shrine_iron_ots.png) · [Duelist ISO](qa/full_s3_frostleaf_iso.png) · [Duelist OTS](qa/full_s3_frostleaf_ots.png).
- On the first fit, the kite pointed sideways. Measuring the animated holder showed its X axis about 0.987 aligned to world up while blocking. Rotating the shield geometry in its own plane fixed all three without moving the pivot or the arm. A straight rear view naturally hides much of the forward-held pike and shield behind the hero. The gallery includes the unaltered rear view plus a separately turned camera. In-frame bounds do not prove freedom from self-occlusion or clipping through every attack frame.
- [Browser gallery](gallery.html) tested locally in Chrome with SwiftShader WebGL2. All 13 models drew nonempty pixels. Rotation, scene selection, keyboard navigation, every sheet and every applicable camera view passed. Layout checks ranged from 320 to 1920 px. With no WebGL2 the sheet is the fallback.

### Performance evidence

The stock `tools/perf/stress_test.gd` ran through the copied lock wrapper with the Shrine-Iron pike, kite and swords bound in memory. Intel UHD Graphics, 1920 × 1080 off-screen window, four ordinary enemies, one caster, one summoner, one boss and the maiden. The first measurement lasted 10 s per quality and the repeat 12 s, after the standard warm-up. These are short whole-scene samples. The test did not isolate the cost of the weapons.

| Role and run | Quality | Average FPS | 1% low | Worst ms | Max draws | Max triangles |
|---|---|---:|---:|---:|---:|---:|
| [Guardian](qa/crowd_lancer.log) | Low | 167.0 | 88.9 | 19.3 | 82 | 87,815 |
| [Guardian repeat](qa/repeat_lancer.log) | Low | 156.0 | 85.4 | 23.6 | 85 | 87,827 |
| [Duelist](qa/crowd_swordsman.log) | Low | 142.8 | 63.3 | 48.7 | 91 | 86,739 |
| [Duelist repeat](qa/repeat_swordsman.log) | Low | 171.5 | 92.4 | 14.8 | 92 | 86,747 |
| Guardian | Medium | 89.8 | 26.4 | 179.4 | 92 | 172,728 |
| Guardian repeat | Medium | 93.4 | 65.3 | 16.2 | 97 | 172,744 |
| Duelist | Medium | 91.2 | 34.4 | 59.1 | 97 | 170,756 |
| Duelist repeat | Medium | 91.6 | 61.2 | 19.8 | 111 | 170,916 |

Low met the project's average FPS, draw and triangle targets in both runs. Medium's outline pass exceeded the Low triangle target. Its first samples had spikes that did not repeat at the same severity. No cause was established. Two earlier four-enemy setup runs were excluded after correcting PowerShell argument quoting. The unmodified live game, long gameplay, every animation frame and game-side equip/drop logic remain untested.

## Local workspace and reproduction

The local `stage/` folder is an isolated working copy. The clean archive excludes it, the import cache, temporary files and the source project's original models. The copied `tools/godot.ps1` uses an exclusive, read-only handle on the existing shared Godot lock. No git command is used. `qa/main.tsv` is the frozen input manifest. `source/build.py` writes GLBs into this pack and its staging project. `source/check.py` creates the five pair displays. `stage/studio.gd` and `stage/cameras.gd` produce the renders. `source/sheets.cjs` combines the sheets and embeds the offline GLB library with Sharp. These are the core replay commands from the local pack folder.

```powershell
python -B source/build.py
python -B source/check.py
.\stage\tools\godot.ps1 --headless --import
.\stage\tools\godot.ps1 --headless -s tools/perf/model_report.gd
.\stage\tools\godot.ps1 --resolution 640x360 -s studio.gd
.\stage\tools\godot.ps1 --resolution 1920x1080 --fixed-fps 60 -s cameras.gd
.\stage\tools\godot.ps1 -s stress39.gd '--' '--enemies=monster:4,caster:1,summoner:1,boss:1' --extras=maiden --seconds=12 --class=lancer
.\stage\tools\godot.ps1 -s stress39.gd '--' '--enemies=monster:4,caster:1,summoner:1,boss:1' --extras=maiden --seconds=12 --class=swordsman
node source/sheets.cjs
```

The Python build uses NumPy and Pillow. Use the same isolated APPDATA, LOCALAPPDATA, TEMP, TMP and USERPROFILE under this pack's `qa/` for a rerun. Node needs Sharp on its module search path. The gallery itself needs no installation.
