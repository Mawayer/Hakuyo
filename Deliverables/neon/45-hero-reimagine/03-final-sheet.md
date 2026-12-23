# Pack 45 — Final Hero Design Sheet (Direction A · Shrine-Stitched Castaway)

## 1. Visual Deliverables

- **Final 3-View Turnaround (with orthographic `1.20 m` proportion guides):** [final/final_turnaround.png](final/final_turnaround.png)
- **4-Face Expression Sheet:** [final/final_expressions.png](final/final_expressions.png)
  - *Calm / Determined* (default exploration & shrine quiet)
  - *Combat Focus* (resolute narrowed gaze during strikes, Guard, and Crystal Flurry)
  - *Hurt / Guard-Broken* (wincing recoil during stagger/guard break)
  - *Warm Relief* (gentle smile on shrine restoration or Haru/Shiori dialogue)
- **Exact Hex Colour Palette Sheet:** [final/final_palette.png](final/final_palette.png)
- **Hakuyō Rarity Leaf Effects Sheet (Blank / Verdant / Amber):** [final/final_rarity_leaves.png](final/final_rarity_leaves.png)

---

## 2. Final Colour Palette (Hex Specification)

| Group | Swatch Name | Hex | Role & Lighting Notes |
| --- | --- | --- | --- |
| **Hair** | Moon-Silver Lit | `#E6EAF2` | Crown & top hair lock planes (cool shift separates from ivory tunic) |
| **Hair** | Silver Midtone | `#C3CBE0` | Sculpted mid-plane clumps |
| **Hair** | Twilight Shade | `#8F9AB5` | Nape & underside shadow (harmonizes with global violet `shade_color`) |
| **Skin** | Warm Skin Base | `#F7D2B5` | Face & simplified mitten-chibi hands |
| **Skin** | Peach Blush | `#E8A58E` | Cheek warmth & nose bridge softness |
| **Eyes** | Molten Amber | `#E89A28` | Primary iris body (high contrast against cool silver hair) |
| **Eyes** | Amber Glow | `#FFD06A` | Lower iris crescent & bright specular catchlight |
| **Eyes** | Espresso Lash | `#2E1E24` | Crisp upper lash arch, pupil & brows |
| **Scarf** | Shrine Crimson | `#C82E2C` | Sculpted cowl collar & stepped back swallowtails (distinct from Boss Red `#F52942`) |
| **Scarf** | Plum-Red Fold | `#7A1826` | Deep cowl & underside shadow folds |
| **Scarf** | Leaf Thread | `#F4EBDC` | Subtle stitched Hakuyō leaf emblem on back tail hem (aunt's embroidery) |
| **Garment** | Parchment Ivory | `#EFE6D5` | Warm natural-linen coastal haori tunic |
| **Garment** | Linen Shadow | `#C8B9A6` | Soft hem pleat & sleeve fold shadows |
| **Garment** | Coastal Indigo | `#263750` | Bold V-lapel trim, sleeve cuffs & tucked trousers |
| **Garment** | Deep Navy Shade | `#1A2438` | Trouser fold shadows |
| **Leather** | Cedar Rope Obi | `#7B4E32` | Woven waist obi sash & tucked drop knot |
| **Leather** | Mahogany Boot | `#6B4229` | Cuffed castaway boots (dark sole `#3A241A`, brass buckle `#C99848`) |
| **Outline** | Ink Outline | `#2B1C29` | Medium-quality `0.016 m` inverted-hull outline (matches `outline.gdshader`) |

---

## 3. Hakuyō Rarity Leaf Effects Integration (`D152`)

Uses the existing zero-CPU GPU `MultiMeshInstance3D` system (`shaders/rarity_leaves.gdshader` + `scripts/actors/gear_look.gd`), adding **0 extra textures, 0 lights, and at most 1 draw call** (`render_priority = 5`, strictly behind combat telegraphs and slash arcs):

| Rarity | Colour (Body → Vein) | Count / Tris / Draws | Placement & Visual Interaction on the Redesigned Hero |
| --- | --- | :---: | --- |
| **Blank** | `#F2F2F2` | `0` / `0` / `0` | Completely quiet—preserves the humble castaway/plain-steel start with zero visual noise. |
| **Verdant** | `#5CC975` → `#DFFCE7` | `3` / `30` / `1` | Slow, calm pine-jade drift (`speed 0.26`, `opacity 0.64`, `height 0.20–0.88 m`, `radius 0.27–0.43 m`). Complements the deep coastal-indigo cuffs/trousers and parchment haori while staying visibly calmer than Shiori's bright `#5EE89C` heal bursts. |
| **Amber** | `#F09A3E` → `#FFF3C8` | `6` / `60` / `1` | Warm luminous burnt-amber leaves rising in a staggered golden-angle helix (`speed 0.34`, `opacity 0.90`, `height 0.20–0.96 m`, `radius 0.27–0.43 m`). Echoes the Ward's molten-amber eyes (`#E89A28`) and brass obi buckle while framing the lower shoulders and torso cleanly—**never crossing the face, parted fringe, or eyes** in either ISO or OTS cameras. |
