# Pack 45 — Three Redesign Directions & Selection

All three directions preserve the Ward's exact **`1 : 2.5` chibi head-to-body ratio** (`1.20 m`), the **castaway start** (empty hands, silver hair, amber eyes, crimson scarf, ivory tunic, indigo trousers, worn brown boots), and compatibility with both classes (**Guardian** & **Duelist**) and all armor tiers (**T1 Driftwood**, **T2 Cedar**, **Boss 1 Rare**).

---

## 1. Comparison of the Three Directions

| Direction | Core Pitch | Turnaround | Face Close-Up | Isometric Mock-Up (`nave.jpg`) |
| --- | --- | --- | --- | --- |
| **Direction A — Shrine-Stitched Castaway** | Sculpted coastal kimono-wrapped haori with indigo V-lapel, woven rope-and-leather obi sash, chunky moon-silver locks with parted brow, and twin stepped crimson scarf tails bearing the aunt's subtle stitched Hakuyō leaf motif. | [dir_a_turnaround.png](directions/dir_a_turnaround.png) | [dir_a_face.png](directions/dir_a_face.png) | [dir_a_iso_mockup.png](directions/dir_a_iso_mockup.png) |
| **Direction B — Sea-Worn Drifter** | Punchy wind-swept silver hair crest, bold graphic eyes, open ivory coat over slate-indigo shirt, wide utility belt with side pouch, rolled forearm wraps, steel-capped boots, and flaring notched crimson scarf tails. | [dir_b_turnaround.png](directions/dir_b_turnaround.png) | [dir_b_face.png](directions/dir_b_face.png) | [dir_b_iso_mockup.png](directions/dir_b_iso_mockup.png) |
| **Direction C — Quiet Heir** | Soft rounded moonlit-silver layered bob with asymmetrical cheek-lock, soulful honey-amber eyes, knotted crimson wool muffler with wooden keepsake bead, tailored linen wrap coat with cord belt, and coastal tan shin wraps. | [dir_c_turnaround.png](directions/dir_c_turnaround.png) | [dir_c_face.png](directions/dir_c_face.png) | [dir_c_iso_mockup.png](directions/dir_c_iso_mockup.png) |

---

## 2. Evaluation Against Hakuyō's Criteria

| Criterion | Direction A (Shrine-Stitched) | Direction B (Sea-Worn Drifter) | Direction C (Quiet Heir) |
| --- | --- | --- | --- |
| **Isometric readability (~118 px)** | **Best:** Crisp moon-silver crown, bold indigo V-frame separating ivory tunic from skin, unobstructed amber eyes, unmistakable crimson cowl + back tail. | **Strong:** High contrast & dynamic crest, though the flaring scarf silhouette gets busy when paired with weapons. | **Good, slightly softer:** Narrower cream-on-cream front lapel and rounder hair silhouette soften contrast on mid-tone stone. |
| **OTS / TERA back view** | **Best:** Layered sculpted hair nape, stepped twin crimson tails with leaf embroidery, rope obi, and subtle split-hem back pleat make the back view iconic. | **Mixed:** Dramatic flying scarf reads well, but horizontal flare sticks out awkwardly when idle and reads stiff on a static 24-bone rig (no scarf bones). | **Good:** Clean single back tail and rounded hair, though simpler and less dynamic than A. |
| **World & NPC cohesion (`npcs.jpg`)** | **Best:** Looks hand-crafted by the exact same artist as Old Haru, Shiori, Sachi, Ren, and Yuzu—authentic Japanese coastal shrine aesthetic. | **Fair:** Belt buckle, hip pouch, rolled bracers, and steel toe caps lean more generic Western JRPG adventurer than Dusk Coast. | **Strong:** Matches the grieving, quiet storybook mood beautifully. |
| **Armor Tier (T1 / T2 / Rare) & Layer-B Pad fit** | **Best:** Compact shoulders clear `LeftShoulder`/`RightShoulder` pauldrons cleanly; indigo V-lapel & horizontal obi align naturally with 40a/40b UV seams; no hip pouch or flaring scarf to clip. | **Risky:** Horizontal scarf tails cut directly through Guardian's `LeftShoulder` pauldron & Duelist's asymmetric left mantle; belt pouch complicates Layer-A repaints. | **Good:** Compact shoulders and clean coat surface work well with Layer-A/B armor. |
| **Outline & Low-Poly safety (`<= 12k` tris)** | **Best:** 6–7 large closed hair clumps, thick ribbon scarf tails, zero thin spikes -> clean `0.016 m` inverted-hull outlines. | **Moderate:** More angular spiky hair tips and protruding scarf forks increase outline pinch risk. | **Strong:** Very smooth outline-safe hair and coat volumes. |

---

## 3. Selected Winner: **Direction A — Shrine-Stitched Castaway**

**Why Direction A wins:**
1. **Unmistakable in both cameras:** Solves the current hero's two worst weaknesses at once—parted chunky hair gives a crisp, readable face in isometric combat (`~118 px`), while the sculpted twin-tail crimson scarf with the aunt's stitched Hakuyō leaf, woven obi, and pleated hem make the over-the-shoulder back camera feel genuinely iconic.
2. **Deeply rooted in Hakuyō's lore and cast:** The kimono-wrapped coastal haori and subtle white-thread Hakuyō leaf stitch on the scarf hem tie directly to the aunt's embroidery (`01-story-and-lore.md`) and sit effortlessly beside Old Haru, Shiori, Issei, Sachi, Ren, and Yuzu (`img/npcs.jpg`).
3. **Zero armor/rig friction:** Compact shoulders clear every Layer-B Guardian/Duelist shoulder pad (`40a`/`40b`) and weapon back-sheath (`Spine`), the V-lapel/obi structure doubles as a natural canvas for T1/T2/Rare Layer-A UV repaints, and all forms are clean, closed volumes safe for Medium quality's inverted-hull outline and `<= 12,000` triangle budget.

**Refinements carried into the Final Sheet (Step 3):**
- Simplify hands to clean rounded chibi mitten-hands (with distinct thumb) matching `hero.glb`'s zero-finger-bone `_curl_hands()` weapon grip pipeline and eliminating finger-gap outline static.
- Keep both stepped crimson swallowtail ribbons visible in the back view, angled cleanly along the upper-left back so they frame the back silhouette without blocking back-sheathed Duelist blades or Guardian pike.
- Keep hair locks bold and smooth (6–7 sculptural clusters) with crisp cool-silver/warm-ivory value separation.
