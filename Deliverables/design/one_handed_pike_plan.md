# One-Handed Pike Plan (Existing Meshy Asset + Blender 5.2)

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-15
- **Audience:** Claude (Orchestrator) → Implementor Claude Code session (+ follow-up Astra animation brief)
- **Status:** Ready for orchestrator dispatch (Lior approved using the existing Meshy pike + Blender 5.2, 0 Meshy credits)
- **Credit spend:** **0 Meshy credits** (free download of existing Pro-plan task `01a25755-9820-70d9-9b34-905ca259471c`)
- **Target baseline:** `main` (`e108a3a` / `0c8cad4`, after PR #37/#38)

---

## 1. Goal & Design Intent

Replace the hero's (`The Ward`, `1.20 m` chibi rig) current `0.62 m` one-handed short sword with a **one-handed pike / winged spear (jumonji-yari)** wielded in the right hand alongside the buckler in the left hand (TERA Lancer feel: one-handed polearm + shield, balanced with a forward-projecting shaft/spearhead and a counterweight butt extending behind the wrist).

This plan reuses the **existing stylized winged pike already in Lior's Meshy account** (`01a25755-9820-70d9-9b34-905ca259471c`), cleaned and adapted for one-handed chibi use in headless **Blender 5.2** (`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`), and wires it into the game without breaking `docs/PERF_BUDGET.md` or `tools/run_autotest.ps1`.

---

## 2. Source Asset (Measured from Meshy)

- **Meshy Task ID:** `01a25755-9820-70d9-9b34-905ca259471c`
- **Task Type / Model:** `image-to-3d`, `ai_model: "meshy-t2.5"` (`smart-topology`, `triangle`), `textured: true`
- **Download:** `download_model(task_id="01a25755-9820-70d9-9b34-905ca259471c", format="glb")` — **0 credits** (unlimited downloads on Pro plan)
- **Visual description:** Dark brown wood shaft, crimson-wrapped grip band with gold collars, crimson cord tassel below the head, gold diamond collar, crescent cross-wings, and faceted silver leaf-shaped spearhead. Matches Hakuyō's repainted Ward (ivory surcoat, indigo trim, crimson scarf) and buckler (dark iron + crimson ring).

### Raw GLB Measurements (Verified in Blender 5.2)

| Metric | Raw Meshy Pike | Current `sword.glb` | Prop Cap (`docs/PERF_BUDGET.md`) | Action Needed |
| --- | --- | --- | --- | --- |
| Triangles | `2,734` | `1,985` | `<= 2,500` | Decimate to `~2,100–2,250` tris |
| Vertices | `2,219` | `1,459` | `<= 3,000` | Weld UV-split dupes + decimate (`<= 2,000`) |
| Loose islands | `72` | `1` (clean) | — | Merge-by-distance (`0.0005 m`) + remove tiny floating specks (keep the hanging crimson tassel!) |
| Materials | `1` (`Material_0`) | `1` (`Material_0`) | `1` | Keep `1` `Principled BSDF` + `Image Texture` only |
| Texture | `2048×2048` PNG (`3.53 MB` embedded) | `512×512` PNG (`214 KB`) | `512×512` (`1024²` hero weapon exception) | Downscale to `512×512` PNG (passes `model_report.gd` with zero script edits; `1024×1024` optional if `pike` is added to `TEX_EXCEPTIONS`) |
| Combined files | `3.64 MB` | `~0.5 MB` | `<= 1.0 MB` | Downscaled `512²` GLB + extracted PNG will land at `~0.45–0.65 MB` |
| Bones / Clips | `0` / `0` | `0` / `0` | `0` / `0` | Keep static (`0` bones, `0` clips) |
| Local Bounds (glTF Y-up) | `X: [-0.0955, +0.0955]`<br>`Y: [-0.4758, +0.4758]` (span `0.9517`)<br>`Z: [-0.0212, +0.0208]` | `X: [-0.1372, +0.1333]`<br>`Y: [-0.1700, +0.8300]` (span `1.0000`)<br>`Z: [-0.0670, +0.0660]` | Normalized length `1.0` along `+Y`, origin at grip | Normalize to `1.0` along `+Y`, move origin to one-handed grip |

### Shaft Cross-Section Profile (Measured Along Raw Y)

- `0–10%` (`y = -0.476 .. -0.381`): Butt cap, `width_X = 0.032`, `thick_Z = 0.032`
- `10–50%` (`y = -0.381 .. 0.000`): Lower wooden shaft (`width_X ≈ 0.027`, `thick_Z ≈ 0.028`)
- `40–58%` (`y ≈ -0.08 .. +0.08`): **Crimson-wrapped grip band** with gold collars (`width_X ≈ 0.028` shaft + tassel overhang)
- `55–68%` (`y ≈ +0.05 .. +0.18`): Hanging crimson tassel (`width_X ≈ 0.08`, `n = 991` verts — **high triangle density lives here; preserve silhouette during decimation**)
- `70–100%` (`y = +0.190 .. +0.476`): Crescent cross-wings (`width_X = 0.191`) + leaf spearhead tip

---

## 3. Blender 5.2 Post-Processing Spec (Implementor Script)

Write a reproducible headless Blender script (e.g., `tools/prop_cleanup/build_pike.py`, run with `& "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --python tools/prop_cleanup/build_pike.py`) that transforms `assets/props/pike/source/pike_v1.glb` into `assets/props/pike/pike.glb`:

1. **Import & Mesh Cleanup:**
   - Import `pike_v1.glb` into an empty scene.
   - Join all mesh objects (currently 1 mesh `geometry_0`), apply all transforms (`location`, `rotation`, `scale`).
   - Weld coincident vertices with `bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)` (note: preserves `UVMap` seams cleanly).
   - Detect connected islands; delete only genuine micro-debris islands (e.g., `< 8` faces and bounding diagonal `< 0.015` units). **Do NOT delete the tassel** (verify in renders that the crimson tassel remains intact).
   - Recalculate outward normals (`bmesh.ops.recalc_face_normals`).

2. **One-Handed TERA-Style Proportions & Grip Origin (Critical):**
   - **Shaft thickness & hand-curl fit:** In `config/assets.cfg:39`, `hero` `hand_curl` curls the right fingers around a grip of radius `~2.5 cm` (`5.0 cm` diameter; `grip = 0.032 m` includes half a finger). Raw shaft diameter at `size = 1.15 m` is `0.027 / 0.952 * 1.15 = 3.3 cm` — slightly thin for chibi readability and the curled hand.
     - Scale the shaft radially (`X` and `Y` in Blender Z-up; `X` and `Z` in glTF) by **`1.25×`–`1.30×`** along the lower/middle shaft below the wings (or uniform `1.20×` in `X`/`Z` across the whole mesh — check visually so the spearhead stays crisp and chunky rather than bloated). Target grip world diameter: **`~4.2–4.8 cm`**.
   - **One-handed grip balance (origin placement):**
     - On the raw mesh, the crimson grip band sits near `45–55%` height (balanced for a two-handed staff). For a **one-handed TERA-style lance/pike** held in `RightHand`, the grip should sit closer to the rear (`~28–33%` from the butt) so ~`68–72%` projects forward and ~`28–32%` acts as a rear counterweight that does not stab through the hero's shoulder/torso.
     - **Recommended approach in Blender:** Compress the plain wooden shaft segment *below* the crimson grip (`10–40%` height, which is a clean cylinder segment!) slightly along Z (Blender up) so the crimson-wrapped grip moves down to `~28–32%` of total length while keeping the butt cap, crimson wrap, tassel, and winged head completely undistorted.
     - Place mesh origin `(0, 0, 0)` at the center of the crimson grip (`X = 0`, `Y = 0` in Blender; `Z = 0` at grip center).
   - **Unit Normalization (Must match `sword.glb`):**
     - Uniformly scale the finished mesh so total length along Blender `+Z` (glTF `+Y`) equals **`1.0000`** exact unit:
       - `min_Y (glTF) ≈ -0.30` (butt counterweight)
       - `max_Y (glTF) ≈ +0.70` (spearhead tip)
       - `size_Y (glTF) = 1.0000`
     - Verify axis alignment matches `sword.glb`:
       - glTF `+Y` (Blender `+Z`) = shaft axis pointing toward tip
       - glTF `X` = crescent cross-wings width (cutting/sweep plane)
       - glTF `Z` (Blender `Y`) = thin thickness axis (flat facing palm)
     - **Why `max_Y > abs(min_Y)` matters:** `scripts/actors/character_visual.gd:928` (`_measure_blade`) computes `tip[axis] = hi if absf(hi) >= absf(lo) else lo`. Because `0.70 > 0.30`, `_measure_blade()` automatically picks the `+Y` spearhead tip with **zero code changes**.

3. **Decimation to Budget:**
   - Add `DECIMATE` modifier (`decimate_type='COLLAPSE'`, `use_collapse_triangulate=True`, `delimit={'UV'}` to protect UV seams) tuned to **`~2,100–2,250` triangles** (safely under `2,500` tris and `3,000` verts).
   - Verify with `mesh.calc_loop_triangles()` that `tris <= 2500` and `verts <= 3000`.

4. **Texture & Material Cleanup:**
   - Extract `Image_0` (`2048×2048`), resize with Lanczos to **`512×512`** PNG (matching `sword.glb` and `docs/PERF_BUDGET.md` prop cap), repack into the single `Material_0` (`Principled BSDF` base color only, roughness `1.0`, metallic `0.0` — `CharacterVisual._apply_toon()` reads `albedo_texture` only).
   - Export GLB (`export_format='GLB'`, `export_yup=True`, `export_materials='EXPORT'`, `export_texcoords=True`, `export_normals=True`, `export_tangents=False`, `export_animations=False`, `export_skins=False`).
   - Confirm exported `.glb` size is `<= 0.45 MB` so `.glb` + Godot-extracted `.png` stays well under the `1.0 MB` prop cap.

---

## 4. Codebase Integration Plan & Critical Gotchas

### 4.1 Files to Add / Edit (Implementor Branch: `claude/one-handed-pike`)

| File | Change | Notes |
| --- | --- | --- |
| `assets/props/pike/source/.gdignore` | **[NEW]** | Prevents Godot from importing raw Meshy source |
| `assets/props/pike/source/pike_v1.glb` | **[NEW]** | Raw untouched download of `01a25755-9820-70d9-9b34-905ca259471c` |
| `assets/props/pike/pike.glb` (+ `.import`, `pike_Image_0.png`, `.import`) | **[NEW]** | Blender-cleaned game-ready prop; commit `*.import` / `*.uid` per `AGENTS.md` |
| `tools/prop_cleanup/build_pike.py` | **[NEW]** | Reproducible headless Blender 5.2 cleanup script |
| `assets/SOURCES.md` | **[MODIFY]** | Add provenance row for `01a25755-9820-70d9-9b34-905ca259471c` (`0` new credits; note existing task reused) |
| `config/assets.cfg` | **[MODIFY]** | Update `[prop_sword]` (see §4.2 below) + re-measured `sw_cut1..3` clip stats from `--measure-hits` |
| `config/hero_moves.cfg` & `assets/characters/hero/moves.res` | **[MODIFY]** | **Required for floor-clearance autotest** (see §4.3 below!) |
| `scripts/core/equipment.gd` *(optional — ask Lior)* | **[PROPOSAL]** | `NAMES := {SWORD: "Pike", BUCKLER: "Buckler"}` if renaming display label on `I` screen; keep internal ID `item_t1_weapon_sword` & `prop_sword` section name to avoid churning `autotest.gd` / `hero.gd:192` / `data_draft/items.json` unless Lior asks for a full rename |

*(Keep `assets/props/sword/` in place until Lior confirms removing the old sword asset — `model_report.gd` checks all folders in `assets/props/`, and both `sword` and `pike` will pass.)*

### 4.2 Exact `config/assets.cfg` Starting Values (`[prop_sword]`)

Keep the section name `[prop_sword]` (since `scripts/actors/hero.gd:192` reads `AssetConfig.get_value("prop_sword", "blade_radius", 0.05)`) and swap its model and geometry settings:

```ini
[prop_sword]
owner="hero"
weapon=true
; 0.55 starts the hit capsule and BladeTrail right at the winged spearhead collar,
; ignoring the lower wooden shaft and grip
blade_from=0.55
blade_radius=0.06
model="res://assets/props/pike/pike.glb"
bone="RightHand"
; Recommended starting world length on the 1.20 m chibi hero (1.10-1.20 m reads clearly
; as a one-handed pike/lance; forward reach ~0.77-0.84 m, rear counterweight ~0.33-0.36 m)
size=1.15
; Same palm-aligned grip convention as sword.glb; fine-tune visually in Blender/Godot
offset_position=Vector3(-0.038, 0.055, -0.025)
offset_rotation_deg=Vector3(0, 90, 90)
; Back-sheathed diagonal placement raised slightly so the longer butt/tip clears the floor
sheath_bone="Spine"
sheath_offset_position=Vector3(0.05, 0.28, -0.13)
sheath_rotation_deg=Vector3(0, 0, 148)
```

> **Check `BladeTrail` (`scripts/actors/blade_trail.gd:44–46`):** `BladeTrail` interpolates from `hilt.lerp(tip, 0.4)` to `tip`, where `hilt = blade_base_local = tip * blade_from`. With `blade_from = 0.55`, the ribbon starts at `0.55 + 0.4 * 0.45 = 0.73` of forward reach — right across the crescent wings and spearhead tip!

### 4.3 Critical Autotest Gotcha: Floor & Shield Clearance (`scripts/core/autotest.gd:1518–1520`)

> [!WARNING]
> **Direct prop swap WITHOUT updating `config/hero_moves.cfg` WILL FAIL `autotest.gd:1520`!**

Measured exact math from `config/hero_moves.cfg` and `scripts/core/autotest.gd:1518–1520`:
- `autotest.gd:1518`: `_check(gap >= 0.04, "%s: the sword stays clear of the shield ...")`
- `autotest.gd:1520`: `_check(low >= 0.05, "%s: the blade tip never reaches the floor ...")`
- In current `config/hero_moves.cfg`:
  - `sword_cut3` finishes at `t = 0.3413333` with `hand.y = 0.450 m` and `blade.y = -0.684` (`~43°` downward).
  - With the `0.62 m` sword (`forward = 0.62 × 0.83 = 0.515 m`): `tip.y = 0.450 + 0.515 × (-0.684) = +0.098 m` (`>= 0.05 m`, **PASS**).
  - With a `1.15 m` pike (`forward = 1.15 × 0.70 = 0.805 m`): `tip.y = 0.450 + 0.805 × (-0.684) = -0.101 m` (**10 cm underground → FAIL!**).
  - `sword_cut1` (`t = 0.273`: `hand.y = 0.479`, `blade.y = -0.472`) also drops to `0.479 - 0.380 = +0.099 m` (tight, check shield clearance too), and `sword_cut2` (`t = 0.270`: `hand.y = 0.472`, `blade.y = -0.448`) drops to `+0.111 m`.

**How the implementor should handle this cleanly:**
1. **Minimum fix for the Prop-Swap PR (keep autotests 100% green):**
   - Level out the downward finish pitch (`blade.y`) on `sword_cut3` (from `-0.684` to around `-0.35 .. -0.40`) and verify `sword_cut1` / `sword_cut2` clearance with `run_game.bat -- --bake-moves` (pose baker prints exact `blade-shield`, `blade-head`, `blade-torso` clearance warnings!).
   - Also check the **rear counterweight butt** (`-0.30 × size ≈ -0.35 m` behind `RightHand`) in `combat_idle`, `sword_cut1..3`, `shield_block`, and `roll` (sheathed) via screenshots so the butt doesn't stab through the hero's chest or head.
   - Re-bake `assets/characters/hero/moves.res` (`run_game.bat -- --bake-moves`) and re-measure hit windows/arcs (`run_game.bat -- --measure-hits`).
   - Also check `autotest.gd` combat/reach assumptions if any test places a monster "just out of reach" (e.g., verify monster test distances still miss/hit as expected with the longer `+0.29 m` reach).
2. **Follow-up Phase 2 — True TERA Lancer Combat Moveset (Astra Brief + Claude Apply):**
   - Once the 3D pike prop is merged and playtested by Lior, dispatch an Astra brief (`AstraInbox/05-pike-combat-moves.md`) to author true **one-handed TERA Lancer animations** in `config/hero_moves.cfg`:
     - **`combat_idle`:** Pike leveled forward-right beside the hip/forearm (TERA Lancer ready stance, tip aimed forward at chest height, buckler angled in front-left).
     - **3-hit pike combo (`sw_cut1..3`):** e.g., Hit 1 quick forward thrust → Hit 2 horizontal winged-head sweep → Hit 3 lunging heavy impale finisher (keeping the `0.15–0.30 s` impact and `>= 0.40 s` duration checks in `autotest.gd:948`).
     - **`shield_block` / `counter` / `crescent`:** Pike couched beside the raised buckler during block; piercing shield-bash + lance counter on `E`.

---

## 5. Verification Checklist (Implementor PR Gate)

Every check below must pass before opening the PR for review:

1. **Blender visual & geometry inspection** (capture screenshots to a temporary folder or images-only review branch, never committed to `main`):
   - Standalone turntable (front, side, 3/4) confirming intact crimson tassel, clean normals, centered straight shaft, crisp `512×512` texture.
   - Mounted on `assets/characters/hero/hero.glb` `RightHand` + `buckler.glb` on `LeftHand` confirming grip fit inside curled fingers and no shaft-through-forearm clipping.
   - Back-sheathed check on `Spine` confirming tip and butt clear the floor.
2. **Performance budget check (`docs/PERF_BUDGET.md`):**
   ```powershell
   godot --headless --path . -s tools/perf/model_report.gd
   ```
   Must exit `0` (`0 model(s) over budget`), showing `pike | prop | <=2500 | <=3000 | 1 | 1 | 512x512 | 0 | 0 | <=1.0 | ok`.
3. **Bake & Hit Measurement:**
   ```powershell
   .\run_game.bat -- --bake-moves
   .\run_game.bat -- --measure-hits
   ```
   Verify `pose_baker.gd` reports zero shield/head/torso clearance warnings and re-baked `moves.res` + updated `config/assets.cfg` clip arcs are committed together.
4. **Full Autotests & Trial Probe (on an idle PC, no other Godot running):**
   ```powershell
   powershell -File tools/run_autotest.ps1
   ```
   Must exit `0` with `0` failures (including `_sword_pose_tests` floor/shield clearance, `_weapon_tests`, `_inventory_tests`, and `_combat_tests`), plus `--probe-trial` if Crossing uses the weapon.
5. **Stress Test (per `docs/PERF_BUDGET.md` for new models):**
   ```powershell
   godot --path . -s tools/perf/stress_test.gd -- --enemies=monster:4,caster:1,summoner:1,boss:1 --extras=maiden
   ```
   Paste `model_report.gd`, `stress_test.gd`, and `run_autotest.ps1` pass counts into the PR.

---

## 6. Open Confirmations for Lior (Optional / Quick Defaults Ready)

Defaults are already baked into this plan so the orchestrator can proceed immediately unless Lior prefers a tweak:
- **World length (`size`):** Default **`1.15 m`** (range `1.10–1.20 m`).
- **UI display name (`equipment.gd`):** Default keep internal IDs as `SWORD` / `prop_sword` and display `"Pike"` on the `I` equipment screen (or keep `"Sword"` until Phase 2 animations land — orchestrator's call with Lior).
- **Old `sword.glb`:** Keep `assets/props/sword/` untouched in this PR as a safe fallback; remove in a later cleanup PR if Lior confirms the pike permanently replaces the sword.
