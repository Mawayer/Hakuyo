# Hakuyō · Pack 45 · Main Hero Visual Redesign (`The Ward`)

Visual redesign package for the main hero ("The Ward"), keeping the exact **`1 : 2.5` chibi ratio (`1.20 m`)**, castaway opening, Guardian/Duelist compatibility, and Layer-A/B armor system (`40a`/`40b`) while elevating silhouette, face clarity, hair sculpture, Dusk Coast colour separation, and both-camera readability at **zero performance cost** (`10,500` tris vs. current `12,000` tris).

---

## Contents

### 1. Current Hero Study
- [01-study.md](01-study.md) — Audit of `hero.glb`, `hero_Material_0_baseColor.png`, Astra packs `30/31/34/36/38/40a`, Neon `40b-armor-t2`, Game Bible lore/art chapters, and `docs/PERF_BUDGET.md`.

### 2. Three Redesign Directions & Selection
- [02-directions-and-selection.md](02-directions-and-selection.md) — Full comparison and why **Direction A (Shrine-Stitched Castaway)** wins.
- **Direction A — Shrine-Stitched Castaway *(Winner)*:**
  - [directions/dir_a_turnaround.png](directions/dir_a_turnaround.png) · [directions/dir_a_face.png](directions/dir_a_face.png) · [directions/dir_a_iso_mockup.png](directions/dir_a_iso_mockup.png)
- **Direction B — Sea-Worn Drifter:**
  - [directions/dir_b_turnaround.png](directions/dir_b_turnaround.png) · [directions/dir_b_face.png](directions/dir_b_face.png) · [directions/dir_b_iso_mockup.png](directions/dir_b_iso_mockup.png)
- **Direction C — Quiet Heir:**
  - [directions/dir_c_turnaround.png](directions/dir_c_turnaround.png) · [directions/dir_c_face.png](directions/dir_c_face.png) · [directions/dir_c_iso_mockup.png](directions/dir_c_iso_mockup.png)

### 3. Final Refined Design Sheet (Direction A)
- [03-final-sheet.md](03-final-sheet.md) — Exact hex palette table and Blank/Verdant/Amber Hakuyō leaf integration spec.
- [final/final_turnaround.png](final/final_turnaround.png) — Final 3-view orthographic turnaround (`1.20 m` scale ruler, mitten-simple hands, compact shoulders).
- [final/final_expressions.png](final/final_expressions.png) — 4-face expression sheet (*Calm/Determined*, *Combat Focus*, *Hurt/Guard-Broken*, *Warm Relief*).
- [final/final_palette.png](final/final_palette.png) — Exact hex colour swatch sheet (`24` swatches across hair, skin, eyes, scarf, garments, and rarity leaves).
- [final/final_rarity_leaves.png](final/final_rarity_leaves.png) — Blank (`0`), Verdant (`3`, `#5CC975`), and Amber (`6`, `#F09A3E`) Hakuyō leaf placement sheet.

### 4. Meshy 3D Test Model & Camera Renders
- [04-meshy-test-model.md](04-meshy-test-model.md) — Meshy task IDs, credit accounting (`47` credits total: `35` cr for 3D + `12` cr for Step-3 sheets), and full `PERF_BUDGET.md` measurement table.
- [model/hero_reimagine_test.glb](model/hero_reimagine_test.glb) — Static unrigged test GLB (`10,500` tris, `8,188` verts, `1` material, `1 × 1024²` RGB texture, `1.20 m`, `1.51 MB`).
- [model/hero_reimagine_baseColor_1024.png](model/hero_reimagine_baseColor_1024.png) — Budget-compliant `1024×1024` base color texture.
- [model/render_isometric.png](model/render_isometric.png) — True gameplay isometric distance + close isometric inspection.
- [model/render_close_tera.png](model/render_close_tera.png) — Close 3/4 Front + TERA-style Over-the-Shoulder (`58°` FOV, `-18°` pitch) back view.
- [model/render_before_after.png](model/render_before_after.png) — Direct side-by-side comparison vs. current `hero.glb` across Front, Back/OTS, and Isometric views.

### 5. Production Rebuild Spec
- [05-rebuild-spec.md](05-rebuild-spec.md) — Exact triangle/texture targets, unchanged 24-bone hierarchy & animations, retopology + UV + weight-transfer workflow, and zero-cost material/shader notes.
