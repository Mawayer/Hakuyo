# Pack 45 — Study of the Current Hero (`hero.glb`)

## 1. Sources Studied

- **Live hero model & texture:** `assets/characters/hero/hero.glb` (`3,348,432` bytes; `12,000` triangles, `10,369` vertices, `1` mesh `char1`, `1` material `Material_0`, `24` bones, `44` embedded animations, `1.200 m` height, bounding box `0.659 × 1.200 × 0.453 m`) and `assets/characters/hero/hero_Material_0_baseColor.png` (`1024×1024` RGB PNG, `893 KB` embedded / `4.0 MB` GPU uncompressed).
- **Shaders & rigging code:** `shaders/toon.gdshader`, `shaders/outline.gdshader`, `shaders/rarity_leaves.gdshader`, `scripts/actors/character_visual.gd`, `scripts/actors/gear_look.gd`, `config/assets.cfg`.
- **Astra & Neon visual packs:**
  - `Deliverables/astra/30-duelist-attacks/` (`Combo.gif`, `Flurry.gif`, `Passing.gif`, `Spiral.gif`, `Transition.gif`) — Duelist motion readability & mid-action silhouette.
  - `Deliverables/astra/31-duelist-frostleaf/` (`comparison.png`, `frostleaf.png`) — hand-painted painterly blade craftsmanship & Hakuyō leaf inlay style.
  - `Deliverables/astra/34-duelist-guardian-anim/` (`roar-peak-8.272.jpg`) — real Dusk/Tide-Cave isometric crowd scale (`~118 px` hero among dark cultists).
  - `Deliverables/astra/36-duelist-combo-redo/` (`review/comparison.png`) — side-profile and attack-contact readability in isometric view.
  - `Deliverables/astra/38-hud/` (`mockups/wanderer.png`, `mockups/duelist.png`, `stage/hud38/art/portrait.png`, `stage/preview/demo_guardian.png`, `demo_coast.png`) — graphic icon/HUD portrait styling & Dusk Coast atmosphere.
  - `Deliverables/astra/40a-armor-t1/` (`NOTES.md`, `preview/guardian_*`, `preview/duelist_*`) — Layer-A UV repaint + Layer-B clavicle-hinged shoulder pads (T1 Driftwood & Castaway toggle).
  - `Deliverables/neon/40b-armor-t2/` (`NOTES.md`, `preview/*`, `rarity_blank/verdant/amber.png`) — T2 Cedar, Boss 1 Rare (*Sea-Gate Bulwark*, *Tidewalker Haori*), OTS/ISO combat captures, and GPU `MultiMeshInstance3D` Hakuyō Rarity Leaf shader.
- **Game Bible & Performance Budget:**
  - `Deliverables/design/game-bible/01-story-and-lore.md`, `02-world-and-map.md`, `03-classes-and-skills.md`, `05-progression.md`, `08-camera-and-controls.md`, `09-art-and-design-system.md` (plus `img/npcs.jpg`, `img/guardian.jpg`, `img/nave.jpg`).
  - `docs/PERF_BUDGET.md` (Hero cap: `<= 12,000` tris, `<= 14,000` verts, `1 × 1024²` texture, `1` material, `24` bones, `<= 8 MB` files, Low 1080p `>= 60 FPS`, `< 150` draws, `< 150k` scene tris).

---

## 2. Exact Baseline Proportions & Technical Constraints

| Metric | Current `hero.glb` | Design / Budget Target |
| --- | --- | --- |
| Total height | `1.200 m` (`y = 0.000..1.200`) | `1.20 m` (fixed in `assets.cfg`) |
| Head-to-total ratio | `~0.48 m / 1.20 m` = **`1 : 2.5`** (40% head, 60% body) | Keep exact `1 : 2.5` chibi ratio |
| Footprints (W × D) | `0.659 m × 0.453 m` | Keep compatible with `hurt_radius = 0.26 m` |
| Geometry | `12,000` tris / `10,369` verts / `1` mesh | `<= 12,000` tris / `<= 14,000` verts / `1` mesh |
| Texture & Material | `1 × 1024²` RGB (`4.0 MB` GPU), `1` material | `<= 1 × 1024²`, `1` material (zero extra draws) |
| Skeleton | `24` bones (`Hips`..`head_end`/`headfront`, `LeftHand`/`RightHand`, `Spine`) | Exact 24 bone names & hierarchy (D12, `moves.res`) |
| Cameras | ISO ortho (`-30°` pitch, `45°` yaw, `~118 px` tall) & OTS (`58°` FOV, `4.6 m`, `-18°` pitch) | Must read strongly in **both** views (D174) |

---

## 3. What Works in the Current Look (Keep These!)

1. **Chibi proportions (`1 : 2.5`) are spot-on.** At `1.20 m` with a large head, compact torso, and sturdy boots, the Ward reads immediately as an endearing, nimble action-RPG protagonist against the `1.15 m` bell-shaped cultists and towering `2.40 m` Bell Warden.
2. **Light-against-dark gameplay contrast works.** In real Tide Cave / Dusk Coast combat (`34/roar-peak-8.272.jpg`), the bright silver hair and pale ivory upper body instantly separate the player from the dark-cloaked cultists and dusk stone floor.
3. **The crimson scarf is an unmistakable anchor.** Even at `~118 px` tall in isometric view (`40b/guardian_castaway_iso.png`) and from behind in OTS (`guardian_castaway_ots.png`), that warm red band around the neck is the single fastest visual hook that identifies "the player."
4. **Core castaway identity is emotionally grounded.** Silver hair, warm amber eyes, ivory tunic, indigo trousers, and worn brown boots communicate "washed ashore with nothing, not a knight yet" and leave full visual room for T1 → T2 → Rare → T3 armor progression (`05-progression.md`).
5. **Armor-layer compatibility is already proven.** Compact torso geometry with no loose capes or bulky sculpted pauldrons allows Layer-A `1024²` UV repaints (Packs `40a` and `40b`) and Layer-B `BoneAttachment3D` shoulder pads (`LeftShoulder`/`RightShoulder`), helmets (`Head`), and capes (`Spine`) to swap cleanly.

---

## 4. What Holds It Back (Problems to Fix)

### A. Hair Geometry & Inverted-Hull Outline Artifacts (Biggest Visual Flaw)
- The current hair is an auto-generated Meshy v1 cluster of dozens of thin, spiky, self-creasing blades and micro-grooves.
- Under `shaders/outline.gdshader` (`cull_front`, `0.016 m` extrusion on Medium quality), every sharp concavity between tiny hair strands extrudes inward into **jagged black scribbles and ink blobs** across the forehead, cheeks, eyes, and crown (`40b/guardian_castaway_0.png` and `guardian_castaway_170.png`).
- Compared to Astra's approved NPCs (`img/npcs.jpg` — Old Haru, Shiori, Issei, Sachi, Ren, Yuzu), which use **clean, chunky, hand-sculpted hair volumes**, the hero's hair looks messy, noisy, and obviously AI-generated.

### B. Face Obscuration & Weak Expression
- Heavy, noisy bang spikes droop directly over both eyes, dumping black outline specks right across the pupils and eyebrows.
- At isometric distance (`guardian_castaway_iso.png`, `36/comparison.png`), the face collapses into a shadowed grey-black smudge beneath the fringe—the amber eyes and expression vanish completely.
- Up close (`guardian_castaway_0.png`), the facial features are slightly soft/muddy and asymmetrical: faint dot mouth, blurry lower cheek transition, and low-contrast brows that lack the charm and clarity of `img/npcs.jpg` or the graphic punch of `38-hud/portrait.png`.

### C. Boxy, Flat Silhouette (Especially in OTS Back View)
- The ivory tunic is a straight cylinder/rectangle with **zero tailored silhouette break** (no crossover lapel, collar shape, waist cinch, or subtle hem flare).
- The diagonal leather strap and waist belt are merely **flat painted brown stripes** on a smooth tube—in OTS back view (`guardian_castaway_ots.png`), where the player spends most of their time in TERA camera, the hero reads as a lumpy white hairball over a plain beige rectangle with one stubby red strip.
- Sleeves and trousers are featureless straight tubes; cuffs and boot collars lack sculptural thickness.
- Hands exhibit black outline static around the finger gaps where `_curl_hands()` wraps open fingers into tight creases.

### D. Colour Separation & Value Hierarchy
- Warm creamy-silver hair (`#E8E2D4`) and warm cream-ivory tunic (`#F0E4CC`) sit at nearly identical hue and luminance. Under warm dusk light—and especially on the current pale sandstone arena floor—head, neck, and torso merge into one pale beige blob except for the scarf.
- Cool moon-silver hair with lavender-slate shadows vs. warmer natural parchment-ivory linen (anchored by a deeper indigo inner collar/cuff and richer mahogany-leather belt/boots) would immediately restore clean 3-value separation without losing the light-against-dark rule.
- The crimson scarf is currently a flat, bright candy-red (`#E42D26`) with little sculptural shading; deepening its core to weathered shrine-vermilion/crimson with plum-tinted shadows ties it naturally into Dusk Coast lighting and keeps it distinct from Boss Red Slam (`#F52942`).

### E. Fragmented Auto-UV Atlas
- `hero_Material_0_baseColor.png` is shattered into 60+ tiny, irregularly rotated UV islands separated by thick black gutters.
- Mipmapping bleeds dark gutter pixels along eye rims, bangs, and sleeve seams at isometric distance, and forces Layer-A armor repainters (`40a`/`40b`) to paint across fractured seams. A clean, intentional, symmetric UV layout (dedicated high-texel face island + clean contiguous torso/sleeve/trouser/boot shells) improves sharpness at the **exact same `1024²` texture size** with zero runtime cost.

---

## 5. Design Goals for Pack 45

1. **Unify with the world's art bar:** Match the clean, chunky, hand-painted sculptural clarity of Astra's approved NPCs (`npcs.jpg`) and Dusk Coast lighting (`nave.jpg`, `demo_coast.png`), while keeping the graphic readability of `38-hud`.
2. **Sculpted, outline-safe forms:** Bold, clean hair clumps and smooth closed volumes so Medium quality's `0.016 m` inverted-hull outline wraps cleanly around silhouettes without interior black static.
3. **Readable in BOTH cameras:**
   - **Isometric (`~118 px`):** Clear parted fringe revealing bright amber eyes, crisp hair-vs-tunic value break, unmistakable crimson scarf silhouette, clean posture for Pike+Kite Shield and Twin Blades.
   - **Over-the-shoulder (back view):** Memorable sculpted back hair silhouette, stepped wind-swept twin crimson scarf tails (carrying the aunt's subtle white Hakuyō leaf stitch), tailored waist/obi & subtle back hem pleat so the hero looks iconic from behind too.
4. **Drop-in armor & rig readiness:** Keep the `1 : 2.5` ratio, `1.20 m` height, `24` bones, compact shoulder silhouette for Layer-B pads, and clean UV layout for Layer-A T1/T2/Rare armors—at or below `12,000` triangles and `1 × 1024²` texture.
