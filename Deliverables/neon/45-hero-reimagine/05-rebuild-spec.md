# Pack 45 — Production Rebuild Spec for the Real Hero (`hero.glb`)

This spec turns the validated Meshy test mesh (`model/hero_reimagine_test.glb`, `10,500` tris) into a drop-in replacement for `assets/characters/hero/hero.glb` with **zero frame-rate cost**, **zero broken animations**, and full compatibility with Guardian, Duelist, and Layer-A/B armor (`40a`/`40b`).

---

## 1. Strict Asset & Performance Targets (`docs/PERF_BUDGET.md`)

| Constraint | Target for Rebuilt `hero.glb` | Current `hero.glb` | Frame-Rate Impact |
| --- | --- | --- | --- |
| **Triangles** | **`9,500–10,800` tris** (hard cap `<= 12,000`) | `12,000` tris | **0% or faster** (saves `~1.2–2.5k` tris on Low, `~2.4–5.0k` on Medium outline) |
| **Vertices** | **`<= 10,000` verts** (hard cap `<= 14,000`) | `10,369` verts | Slightly less vertex skinning work per tick |
| **Meshes & Materials** | **`1` skinned mesh, `1` material (`doubleSided: false`)** | `1` mesh, `1` material | **0 extra draw calls** |
| **Texture** | **`1 × 1024×1024` RGB PNG** (albedo only; `0` normal/ORM maps) | `1 × 1024×1024` RGB | **0 extra VRAM** (`4.0 MB` lossless, `< 1 MB` if VRAM-compressed later) |
| **Scale & Origin** | Exact **`1.200 m`** height, feet flush at `y = 0.0`, facing **`+Z`** | `1.200 m`, `+Z` (`facing_offset_deg = 180`) | Drop-in match for `config/assets.cfg` |
| **Total File Size** | **`<= 4.5 MB`** (cap `8.0 MB` incl. `moves.res`) | `3.35 MB` GLB / `4.5 MB` total | Same or smaller |

---

## 2. Skeleton, Bones & Animations That Must Stay Unchanged

**Do NOT rename, reparent, reorder, or alter rest-pose axes of any of the 24 bones (D12).** Every clip in `hero.glb` and `assets/characters/hero/moves.res`, every hitbox in `character_visual.gd`, and every weapon/armor attachment depends on these exact names and rest transforms:

### A. Exact 24-Bone Hierarchy (Preserve Verbatim)
- **Root / Lower body:** `Hips` → `LeftUpLeg` → `LeftLeg` → `LeftFoot` → `LeftToeBase`; `Hips` → `RightUpLeg` → `RightLeg` → `RightFoot` → `RightToeBase`
- **Torso / Spine (`UPPER_BODY_BONES`, `TWIST_BACK`, `LEAN`):** `Hips` → `Spine02` → `Spine01` → `Spine`
- **Head (`hurt_capsule`, `Gear_head`):** `Spine` → `neck` → `Head` → `head_end`, `headfront`
- **Arms & Props (`Gear_pad_l/r`, `_curl_hands`, `hand_hitbox_bones`):**
  - `Spine` → `LeftShoulder` → `LeftArm` → `LeftForeArm` → `LeftHand` (mounts `prop_buckler`, Duelist `OffhandSword`, `Gear_pad_l` on `LeftShoulder`)
  - `Spine` → `RightShoulder` → `RightArm` → `RightForeArm` → `RightHand` (mounts `prop_sword`, `prop_pike`, `Gear_pad_r` on `RightShoulder`)
- **Back mounts:** `Spine` mounts `Sheath_prop_sword`, `Sheath_prop_pike`, `UpperBlade`/`LowerBlade` (Duelist stowed pair), and `Gear_cape`.

### B. Animations That Must Keep Working Unchanged
- **Embedded core clips in `hero.glb` referenced by `config/assets.cfg`:** `idle_calm`, `walk`, `run`, `run2`, `run3`, `dash_a`, `dash_b`, `roll`, `hurt`, `death`, `shield_block`, `block3`, `block5`, `block_parry`, `block_guard`, `punch1`, `punch2`, `punch3` (plus keep or cleanly migrate any Lab clips checked by `core_check.gd` / `class_check.gd`).
- **All 36 baked class clips in `assets/characters/hero/moves.res` (`config/hero_moves/{shared,wanderer,guardian,duelist}.cfg`):** Because `moves.res` stores pure bone-rotation/hip-height tracks keyed by exact bone name, preserving the 24-bone rest poses guarantees **100% of Wanderer, Guardian, and Duelist clips play identically with zero re-baking** (verify via `tools/pose_baker.gd --check-only` and `tools/quick_check.ps1`).
- **Procedural hand curling (`_curl_hands()`):** Keep `LeftHand` and `RightHand` mesh palms oriented along `palm: +1 / -1` on bone X with fingers extending along bone `+Y` past `knuckle = 0.055 m` in bone space—or sculpt a clean closed mitten-grip hand and verify `hand_curl` in `assets.cfg` produces zero pinches on all 5 cached variants (`grip`, `fist`, `solo`, `stowed`, `twin`).

---

## 3. Retopology, UV Layout & Skeleton Fitting Workflow

1. **Retopologize `hero_reimagine_test.glb` in Blender (`9,500–10,800` tris):**
   - Treat `hero_reimagine_test.glb` as a sculpted volume guide (do **not** ship Meshy's raw triangulated decimation directly, as auto-triangulation pinches at elbows, knees, and waist).
   - **Triangle budget allocation:** Head & sculpted hair clumps `~3,600` tris (clean closed volumes, zero micro-creases); Torso haori, V-lapel & rope obi `~2,400` tris (3 horizontal deformation loops at `Spine02`/`Spine01`/`Spine` and hem flare); Crimson cowl-scarf & twin stepped back ribbons `~1,000` tris (thick closed ribbons, `>= 14 mm` thick so backfaces never poke through outlines); Arms & mitten-simple hands `~1,500` tris (3 loops per elbow/wrist, simplified thumb + unified finger-mitt); Trousers & cuffed boots `~1,500` tris (3 loops per knee/ankle).
   - **Clearance checks during retopo:** Keep shoulder contour compact inside `hero.glb`'s shoulder volume (`±0.144 m` at `y = 0.677 m`, matching `GearLook._fit()`) so `40a`/`40b` Layer-B shoulder pads seat without clipping; tuck the twin crimson scarf tails snugly against the upper-left back (`z >= -0.11 m`) so they clear `Sheath_prop_sword` (`z = -0.12 m`), `UpperBlade`/`LowerBlade` (`z = -0.148 m`), and `Sheath_prop_pike` (`z = -0.16 m`).
2. **Fit onto the exact existing `hero.glb` Armature:**
   - Import live `assets/characters/hero/hero.glb` as the rig donor (keeping its `Armature`, `24` bones, rest poses, `0.01` cm node scale, and all embedded animation actions untouched).
   - Align the retopologized mesh in rest pose directly onto the donor skeleton's joints (head center on `Head`, chin at `neck`, obi belt at `Hips`/`Spine02`, shoulder pivots on `LeftArm`/`RightArm`, elbows on `LeftForeArm`/`RightForeArm`, palms on `LeftHand`/`RightHand`, knees on `LeftLeg`/`RightLeg`, soles flat at `y = 0.0`).
   - Transfer base skin weights from `hero.glb`'s `char1` mesh via Blender `Data Transfer (Nearest Face Interpolated)`, then manually paint/clean rigid zones:
     - `Head` = `1.0` on skull, face, and hair clumps (zero neck drag on chin).
     - `Spine` = `1.0` on crimson cowl collar; blend `Spine 0.65 / Spine01 0.35` down the hanging scarf tails so they follow chest sway without stretching into the waist.
     - `Spine02`/`Hips` = clean smooth blend across the obi belt and haori hem; zero cross-leg weighting on inner thighs.
     - Clamp to **at most 4 bone weights per vertex** (`LIMIT_TOTAL = 4`, normalized) to match GL Compatibility skinning speed.
3. **Author a Clean, Intentional `1024×1024` UV Atlas (Zero Extra VRAM):**
   - Replace Meshy's fragmented auto-UV with **6 clean, symmetric, non-overlapping islands** padded by `>= 6 px` with dilated edge colours (zero black gutters!):
     - **Face (front hemisphere):** ~`26%` of UV area (highest texel density so molten-amber eyes & brows stay razor-sharp in OTS and ISO).
     - **Hair clumps:** ~`22%` (clean gradient direction from sunlit crown `#E6EAF2` to twilight nape `#8F9AB5`).
     - **Torso / Haori / Obi (front & back mirrored/aligned):** ~`22%` — **critical:** keep torso, sleeves, trousers, and boots in clean contiguous UV blocks so **Layer-A armor repaints (`assets/gear/t1_*`, `t2_*`, `rare_*`, `cos_*`)** can be cleanly re-projected once onto the new UV template and future Tier 3 / Gloves patches become trivial to paint.
     - **Crimson scarf & twin back tails:** ~`10%` (dedicated space for the aunt's subtle `#F4EBDC` stitched Hakuyō leaf motif on the longer tail tip).
     - **Sleeves + Hands:** ~`10%`.
     - **Trousers + Boots:** ~`10%`.
   - **Important integration note:** Changing `hero.glb`'s UVs requires a one-time UV rebake/repaint of the existing Layer-A PNG patches in `assets/gear/` (`t1_*`, `t2_*`, `rare_*`, `cos_*`) using Blender's `Bake Selected to Active` from old `hero.glb` → new `hero.glb` plus brief hand cleanup (about 1–2 hours, `0` Meshy credits). Layer-B rigid shoulder pads (`*.glb`) need **zero** rework if shoulder volume stays matched.

---

## 4. Materials & Shaders (Zero Frame-Rate Cost)

1. **Keep `shaders/toon.gdshader` and `shaders/outline.gdshader` unchanged in draw calls:**
   - Single material slot, unshaded two-band lighting, `cull_back`, `shadows_disabled`, `ARRAY_TANGENT = null`.
   - Keep `outline_width = 0.016` and `outline_color = #2B1C29` on Medium; **bake smooth, averaged vertex normals across hair-clump boundaries** (Blender `Smooth by Angle` / custom averaged face normals on the face so the chin/nose never gets jagged toon shadow steps) — this eliminates interior outline cracks at **0 GPU cost**.
   - **Optional free expression support (later, 0 draw calls):** Reserve a tiny `2×2` eye/mouth sub-region or swap `albedo_texture` via the existing `GearLook` texture pipeline for dialogue portraits (`final_expressions.png` drives the HUD/dialogue portrait frames directly without touching the 3D shader).
2. **Optional zero-visual-change GPU optimization (if bundled in the PR):**
   - As noted in `Deliverables/qa/robust-workflow-plan/`, splitting `toon.gdshader` into an opaque zero-`discard` variant when `screen_door == 0.0 && dissolve == 0.0` restores Early-Z hardware culling on Intel UHD with zero visual change and zero extra draws.
3. **Keep `shaders/rarity_leaves.gdshader` unchanged:**
   - Already runs on GPU `MultiMeshInstance3D` (`1` draw call, `0` CPU/frame, `30` tris Verdant / `60` tris Amber, `height_min = 0.20`, `height_span = 0.68–0.76`, `radius = 0.27–0.43`). On the rebuilt `1.20 m` hero, the orbit sits squarely around torso-to-shoulder height (`0.20–0.96 m`), keeping the face and eyes completely unobstructed.

---

## 5. Verification Gate Before Merging the Rebuilt Hero

1. `tools/perf/model_report.gd` → **`0` models over budget** (`<= 12,000` tris, `<= 14,000` verts, `1 × 1024²`, `1` mat, `24` bones).
2. `tools/quick_check.ps1` → **all passes green** (`moves.res` matches config, `--class-check`, `--core-check`, `--boss-check`, `--shiori-check`, 120 Hz pike-blade & shoulder-pad clearance checks).
3. `tools/perf/stress_test.gd` (12-enemy 1080p Low on Intel UHD) → **average `>= 145 FPS`, 1% low `>= 60 FPS`, `< 150` draws, `< 150k` tris** (equal to or faster than current `hero.glb`).
4. Visual spot-check in both cameras (`V`): ISO (`~118 px`) + TERA OTS back view on Low and Medium quality, across Wanderer, Guardian (T1/T2/Rare + Kite Shield + Pike), Duelist (T1/T2/Rare + Twin Blades), Quickening `#3B8BFF` glow, and Blank/Verdant/Amber leaves.
