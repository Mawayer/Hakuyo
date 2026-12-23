# Pack 45 — Meshy 3D Test Model & Budget Measurement

> **Important:** This GLB is a **static, unrigged 3D test model** saved solely in `Deliverables/neon/45-hero-reimagine/model/` to validate proportions, silhouette, face clarity, back-view appeal, and polycount/texture budgets in both Hakuyō cameras. It is **not** rigged into the game.

---

## 1. Meshy Generation Pipeline & Credits Used

| Step | Meshy Tool & Model | Task ID | Parameters | Credits |
| --- | --- | --- | --- | ---: |
| 1 | `image_to_image` (`nano-banana-3`) — Final Turnaround | `01a2a28b-ce62-7442-b694-56a9ada71d2e` | `16:9` refined turnaround from Dir A | `4` |
| 2 | `image_to_image` (`nano-banana-3`) — 4-Face Expressions | `01a2a28b-dda5-7716-a70b-618706746c45` | `1:1` 2×2 expression sheet from Dir A face | `4` |
| 3 | `image_to_image` (`nano-banana-3`) — Rarity Leaf Ref | `01a2a28b-e8e6-71aa-ac0e-a705345d7e70` | `16:9` 3-panel hero cutout ref | `4` |
| 4 | `multi_image_to_3d` (`meshy-7.5` / `latest`) | `01a2a291-6864-7495-9752-0fb648867f7f` | Front + Side + Back crops, `a-pose`, untextured | `20` |
| 5 | `remesh_model` (Low-Poly Triangle Remesh) | `01a2a292-e026-763a-8f5d-72cf46cebee1` | `topology: triangle`, `target_polycount: 10500` | `5` |
| 6 | `texture_model` (`meshy-n1`, stylized base color) | `01a2a294-e2e9-7468-aea3-f1cea7783414` | `enable_pbr: false`, `2k`, Front turnaround ref | `10` |
| **Total** | **Balance: `85` → `38` credits** | | **3D model subtotal: `35` cr · Step 3 sheets: `12` cr** | **`47`** |

*Only 1 remesh pass was required: `remesh_model` hit **`10,500` triangles** on the first pass (`1,500` triangles below `hero.glb`'s `12,000` count), and `texture_model` preserved the exact `10,500`-triangle / `8,188`-vertex mesh verbatim.*

---

## 2. Measurement vs. Current Hero & `docs/PERF_BUDGET.md`

Because Meshy's minimum texture output is `2048²` and embeds an unused `2048²` normal map (`doubleSided: true`, unscaled height `1.902 m`), the downloaded GLB was normalized in Blender 5.2 (height `1.200 m`, feet at `y = 0`, single `1024²` Lanczos-downsampled base color PNG, unused normal map stripped, `doubleSided: false`) without altering a single triangle or vertex.

| Metric | Current `hero.glb` | `PERF_BUDGET.md` Hero Cap | Raw Meshy Output | Normalized `hero_reimagine_test.glb` | Verdict |
| --- | ---: | ---: | ---: | ---: | :---: |
| **Triangles** | `12,000` | `<= 12,000` | `10,500` | **`10,500`** (`-12.5%` vs hero) | **PASS** |
| **Vertices** | `10,369` | `<= 14,000` | `8,188` | **`8,188`** (`-21.0%` vs hero) | **PASS** |
| **Meshes / Materials** | `1` / `1` | `1` / `1` | `1` / `1` | **`1` / `1`** | **PASS** |
| **Texture Resolution** | `1 × 1024²` RGB | `<= 1 × 1024²` | `2 × 2048²` (albedo + normal) | **`1 × 1024²` RGB** (`4.0 MB` GPU) | **PASS** |
| **Normal / Roughness Maps** | `0` (unshaded toon) | `0` | `1` unused normal map | **`0`** (stripped) | **PASS** |
| **Height / Bounds (W×H×D)** | `0.659 × 1.200 × 0.453 m` | `1.20 m` | `1.028 × 1.902 × 0.800 m` | **`0.648 × 1.200 × 0.505 m`** | **PASS** |
| **GLB File Size** | `3.35 MB` (incl. 44 clips) | `<= 8.0 MB` total | `8.33 MB` | **`1.51 MB`** (`1,584,232` bytes) | **PASS** |
| **Skeleton / Rig** | `24` bones | `24` bones | `0` (test mesh only) | **`0`** (unrigged per brief) | **N/A (test)** |

---

## 3. Rendered Camera Stills (Hakuyō Toon Lighting + Medium Outline)

All stills were rendered in Blender 5.2 using a shader replicating Hakuyō's `shaders/toon.gdshader` (unshaded two-band warm upper-left sun / cool violet shade) and `shaders/outline.gdshader` (`0.012 m` inverted-hull dark-plum outline) on a `1 m` Dusk Coast slate grid:

- **Isometric Camera (`-30°` pitch, `45°` yaw, orthographic — game distance & close inspection):** [model/render_isometric.png](model/render_isometric.png)
- **Close / TERA-Style OTS Camera (`58°` perspective FOV — 3/4 Front & Over-The-Shoulder Back):** [model/render_close_tera.png](model/render_close_tera.png)
- **Direct Before vs. After Comparison (`hero.glb` vs. `hero_reimagine_test.glb` across Front, OTS Back, and Isometric):** [model/render_before_after.png](model/render_before_after.png)
- **Test GLB & `1024²` Texture:** [model/hero_reimagine_test.glb](model/hero_reimagine_test.glb), [model/hero_reimagine_baseColor_1024.png](model/hero_reimagine_baseColor_1024.png)

### Visual Takeaways from the 3D Test
1. **Inverted-hull outline static is eliminated:** Because the hair uses sculpted, closed clumps instead of Meshy v1's thin jagged spikes, the dark-plum outline wraps smoothly around the silhouette with zero black scribbles across the eyes, forehead, or sleeves.
2. **Face reads cleanly in isometric distance:** The parted moon-silver bangs expose both bright amber eyes clearly even at full orthographic game distance (`render_isometric.png`).
3. **OTS back view feels genuinely designed:** The layered nape hair, draped crimson scarf tail, woven cedar obi, and subtle split back hem turn the back camera from a flat cream box into a memorable silhouette.
4. **One known limitation of the raw Meshy test mesh (addressed in `05-rebuild-spec.md`):** Because `texture_model` (`meshy-n1`) only saw the Front view, it did not paint the tiny cream-white Hakuyō leaf stitch onto the back crimson scarf tail, and it used an auto-unwrapped UV layout. The production retopology + clean hand-painted `1024²` UV pass in `05-rebuild-spec.md` fixes both in one step.
