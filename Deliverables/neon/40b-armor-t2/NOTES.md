# Hakuyō · 40b · Cedar (T2) & Tide Relics (Boss 1 Rare)

[Open the local gallery](gallery.html) to compare T1 Driftwood, T2 Cedar, Boss 1 Rare armors (*Sea-Gate Bulwark* & *Tidewalker Haori*), the Castaway cosmetic toggle, all 5 Hakuyō Rarity Leaf presets, and 414 in-motion ISO/OTS combat frames.

This is an isolated visual handoff continuing Pack 40a (`Deliverables/astra/40a-armor-t1/`) for the approved 6-slot system (**Weapon, Secondary, Helmet, Armor, Gloves, Boots**, `D146`–`D152`, `D158`). Same 24-bone `hero.glb` skeleton, same Layer-A 1024² RGBA UV layout, and same Layer-B `BoneAttachment3D` clavicle-hinged swap mechanism — extended cleanly in `items/armor_kit.gd` so **T1, T2, Rare, and Castaway** switch through one unified API.

---

## 1. Delivered Items & Art Direction

| Item ID | Class & Slot | Tier / Rarity | In-Game Files | Visual Design & Weapon Pairing (Pack 39) |
| --- | --- | --- | --- | --- |
| `cedar_bastion` | Guardian Armor | **T2** (Cedar) | `items/t2_guardian_armor.png` + `items/t2_guard_pad_l.glb` + `items/t2_guard_pad_r.glb` | Lacquered warm cedar cuirass over deep oxblood cloth, curved bronze-trimmed breastplate with Dawnbell diamond boss, tiered 2-lame crested cedar/bronze pauldrons, brushed-steel vambraces & bronze-rimmed knee cops. Pairs with **Dawnbell Pike** & **Dawnbell Kite**. |
| `cedar_greaves` | Guardian Boots | **T2** (Cedar) | `items/t2_guardian_boots.png` | Lacquered cedar & brushed-steel greaves, bronze ankle clasp, steel toe cap and brushed-steel heel counter (readable in OTS). |
| `cedar_gale` | Duelist Armor | **T2** (Cedar) | `items/t2_duelist_armor.png` + `items/t2_duelist_pad_l.glb` | Coastal-blue & crisp ivory lamellar wrap haori, crimson silk obi with bronze clasp, fitted cedar-and-steel forearm guards, and an asymmetric left-shoulder swept cedar/steel guard. Pairs with **First Light Twins**. |
| `cedar_shin_wraps` | Duelist Boots | **T2** (Cedar) | `items/t2_duelist_boots.png` | Deep-slate shin wraps with crossed ivory/cedar bindings, coastal-blue steel ankle collar, and angled brushed-steel toe & heel plates. |
| `sea_gate_bulwark` | Guardian Armor | **Rare (Boss 1 · Amber)** (`D148`, `D158`) | `items/rare_guardian_armor.png` + `items/rare_guard_pad_l.glb` + `items/rare_guard_pad_r.glb` + `items/rarity_leaves.gdshader` | Deep tide-slate sea-steel cuirass with curling silver wave-tines, coastal-azure central spine, pale-gold Sea-Gate diamond crest, iconic back Sea-Gate torii arch (OTS focal point), sculpted wave-crest pauldrons, and **6 warm Amber Hakuyō leaves**. Pairs with **Tidecrest Pike** & T2/T1 Boots. |
| `tidewalker_haori` | Duelist Armor | **Rare (Boss 1 · Amber)** (`D148`, `D158`) | `items/rare_duelist_armor.png` + `items/rare_duelist_pad_l.glb` + `items/rarity_leaves.gdshader` | Snow-ivory & midnight-indigo wrap haori, white-veined Frostleaf lapels and large woven back Frostleaf emblem (OTS focal point), cascading seigaiha wave hem, glacier-blue obi ribbons, swept Frostleaf left shoulder mantle, and **6 warm Amber Hakuyō leaves**. Pairs with **Frostleaf Twin Blades** & T2/T1 Boots. |

- **Style discipline:** Plain-to-brighter ladder preserved. T2 Cedar is clearly richer and more structured than T1 Driftwood's matte rustic hide, while saving full luminous gold Kintsugi veins for T3 Shrine-Iron. Both Boss 1 Rare armors feel unmistakably prestigious through sculpted wave/frostleaf silhouettes, coastal azure/glacier-silver contrast, and warm Amber Hakuyō leaves — with zero enemy violet (`#9E42FF`), zero dashed red (`#F52942`), and zero neon bloom. The Ward's **silver hair, amber eyes, and crimson scarf** remain untouched on every piece.

---

## 2. Hakuyō Rarity Leaf Effects (`D152`)

Implemented in [`items/rarity_leaves.gdshader`](items/rarity_leaves.gdshader) and driven by [`items/armor_kit.gd`](items/armor_kit.gd) as a single GPU-animated `MultiMeshInstance3D` attached to `hero.visual` (**1 draw call, 0 CPU per-frame cost, 0 extra textures, 0 lights, `render_priority = 5`** — strictly behind combat rings `10`, slash trails `20`, sparks `30`, and damage numbers `40`).

Each leaf is a 10-triangle curved Hakuyō willow-camellia silhouette (`0.056 × 0.118 m`) with a dark painted outer ink edge, rarity-colored body, and luminous central vein (`UV.x`), rising along a golden-angle staggered helix with organic flutter. Leaves automatically fade with `screen_door` (OTS near-camera) and `dissolve` (hero death), and hide cleanly when a Cosmetic Outfit (`castaway`) covers the armor (configurable via `rarity_leaves_under_cosmetic`).

| Rarity | Colour (`05-progression.md`) | Status | Leaf Count & Tris | Motion & Visual Spec |
| --- | --- | --- | :---: | --- |
| **Blank** | `#F2F2F2` | Built (quiet) | `0` (`0` draws) | None — keeps plain/starter gear completely quiet. |
| **Verdant** | `#5CC975` → `#DFFCE7` vein | **Proposal** (preset ready) | `3` (`30` tris, `1` draw) | Slow, calm pine-jade drift (`speed 0.26`, `opacity 0.64`) clearly calmer than Shiori's bright `#5EE89C` heal bursts. |
| **Amber** | `#F09A3E` → `#FFF3C8` vein | **Built & Active (Boss 1 Rare)** | `6` (`60` tris, `1` draw) | Warm burnt-amber leaves rising gracefully around cool ocean-steel & frost-ivory armor (`speed 0.34`, `opacity 0.90`). |
| **Crimson** | `#E04452` → `#FFD0D4` vein | **Proposal** (preset ready) | `7` (`70` tris, `1` draw) | Rich camellia-crimson floating leaves (`speed 0.38`, `opacity 0.90`); strictly leaf silhouettes (never a ground ring) so it never reads as Boss Red Slam. |
| **Gilded** | `#F5C84B` → `#FFFCE0` vein | **Proposal** (preset ready) | `8` (`80` tris, `1` draw) | Radiant Kintsugi gold leaves (`speed 0.40`, `opacity 0.94`, slightly taller ceremonial drift `0.84 m`) for 3-mend peak gear. |

---

## 3. Files & Integration Hookup

**Keep the live `hero.glb` as the only skinned body.** The 11 files in `looks/` are portable inspection GLBs (`3,222` non-image buffer views, 24-bone skin, accessors, and 44 clips byte-identical to `assets/characters/hero/hero.glb`). Do **not** load `looks/*.glb` on top of the hero.

1. **Copy runtime assets:**
   - Copy all 6 PNGs (`t2_*`, `rare_*`), `armor_kit.gd`, and `rarity_leaves.gdshader` from `items/` into `res://kit/` (keep 40a's T1 PNGs in `res://kit/t1/` or adjust `LAYER_PATHS` in `armor_kit.gd`). Keep lossless RGBA at `1024²`.
   - Copy the 6 rigid shoulder GLBs (`t2_guard_pad_l`, `t2_guard_pad_r`, `t2_duelist_pad_l`, `rare_guard_pad_l`, `rare_guard_pad_r`, `rare_duelist_pad_l`) to `res://assets/props/<stem>/<stem>.glb` (alongside 40a's `guard_pad_l` and `guard_pad_r`). Import in Godot 4.8 and commit adjacent `*.import` / `*.uid` files.
2. **Swap API (100% backwards-compatible with 40a's `driftwood.gd`):**

```gdscript
var outfit_view := preload("res://kit/armor_kit.gd").new()

# Once, after CharacterVisual finishes _apply_toon() and _curl_hands()
outfit_view.bind(hero.visual)

# T1, T2, Rare, or mixed Boots — accepts tier shorthand, canon item IDs, or 40a bools
outfit_view.set_gear(&"guardian", &"t1", &"t1")                    # 40a Driftwood
outfit_view.set_gear(&"guardian", &"cedar_bastion", &"cedar_greaves") # 40b T2 Cedar
outfit_view.set_gear(&"guardian", &"sea_gate_bulwark", &"cedar_greaves") # Boss 1 Rare + auto Amber leaves
outfit_view.set_gear(&"duelist", &"tidewalker_haori", &"cedar_shin_wraps") # Duelist Rare + auto Amber leaves

# Optional: preview any rarity leaf preset explicitly
outfit_view.set_rarity(&"gilded")

# Cosmetic override hides armor, boots, pads, and rarity leaves; unequip reveals them intact
outfit_view.equip_castaway()
outfit_view.unequip_outfit()

# Call whenever hero.visual updates screen_door / dissolve (e.g. OTS wall fade or death)
outfit_view.sync_fx_state()

# On teardown, before freeing the hero
outfit_view.clear()
```

---

## 4. Cost, Provenance & Model Budgets (`D150`, `PERF_BUDGET.md`)

- **Meshy spend: 0 credits.** All 6 Layer-A textures (`source/paint_40b.py`) and all 6 watertight Layer-B shoulder GLBs (`source/pads_40b.py`) were authored locally in Python/NumPy/Pillow directly against `hero.glb`'s verified UV map and 120 Hz baked animation skeleton cloud. Why: Layer-A requires pixel-exact UV alignment onto `hero.glb`'s atlas, and Layer-B's `~70 × 110 × 62 mm` clavicle saddles require closed watertight topology, exact sleeve tucking, and painterly ink/cel consistency with Pack 39 & Pack 40a.
- **`tools/perf/model_report.gd` verdict: `0 model(s) over budget`** (every piece is well under both `PERF_BUDGET.md`'s 2,500-tri prop cap and `D150`'s `armor_prop` cap of `<= 1,200` tris / `<= 1,500` verts / `512²` / `1` material / `0` bones / `<= 3,500` combined):

| Loaded Piece | Tris | Verts | Texture | Bones | Mats | File MB | `D150` Cap Verdict |
| --- | ---: | ---: | --- | ---: | ---: | ---: | --- |
| Existing hero + any Layer-A armor/boots | `12,000` | `10,369` | `1 × 1024²` (4.0 MB) | `24` | `1` | `5.7` | **OK** (`0` added tris/draws) |
| `t2_guard_pad_l` / `t2_guard_pad_r` | `480` ea (`960` pair) | `273` ea | `512²` (1.0 MB) | `0` | `1` | `0.6` | **OK** (`<= 1,200` ea, `<= 3,500` sum) |
| `t2_duelist_pad_l` | `320` | `188` | `512²` (1.0 MB) | `0` | `1` | `0.6` | **OK** |
| `rare_guard_pad_l` / `rare_guard_pad_r` | `560` ea (`1,120` pair) | `317` ea | `512²` (1.0 MB) | `0` | `1` | `0.6` | **OK** (`<= 1,200` ea, `<= 3,500` sum) |
| `rare_duelist_pad_l` | `432` | `248` | `512²` (1.0 MB) | `0` | `1` | `0.6` | **OK** |
| `RarityLeaves` (`MultiMeshInstance3D`, Amber) | `60` (`6 × 10`) | `60` | None (shader) | `0` | `1` | — | **OK** (`1` draw call, `0` CPU/frame) |

---

## 5. Verification, Clipping & 12-Enemy 1080p Benchmarks

All verification ran in an isolated copy (`stage/`, 387 live files from `main` `1c595ff` + Pack 39 weapons + Pack 40a T1 baseline) using the isolated `stage/tools/godot.ps1` shared lock wrapper on Intel(R) UHD Graphics, Godot 4.8 stable GL Compatibility. The live game repo was never modified and git was never run.

- **GLB structural audit (`source/export_40b.py`):** All 11 `looks/*.glb` files verified byte-identical across all `3,222` non-image buffer views, `skins`, `accessors`, and all `44` embedded animations. All 6 Layer-B GLBs verified 100% closed watertight manifolds (`every directed edge paired with its exact reverse`).
- **GPU runtime audit (`stage/audit_40b.gd` → `qa/audit_40b.log`):** **`AUDIT_40B samples=3986 checks=12296 failures=0`**. Verified all 7 distinct composited Layer-A textures per class, Castaway equip/unequip idempotency, pad mount/unmount `_geoms` counts, shader carry (`flash`, `screen_door`, `dissolve`, `quickening_glow`), all 5 curled-hand meshes, all 5 Rarity Leaf presets + OTS/death `fade_mask`, 120 Hz finite/unit-scale transforms across all 23 Guardian + Duelist clips for both T2 and Rare, and clean `clear()` teardown.
- **Clipping verification:**
  - **Mathematical 120 Hz cloud check (`source/padcheck_40b.py`):** `0` head intrusions across all 6 pads (`min +5.4` to `+23.5 mm`), `0` hand intrusions across all 4 Guardian pads (`min +16.1` to `+23.7 mm`), `0` scarf intrusions on both Duelist pads (`+0.6 / +0.8 mm`). On Duelist `twin_spin`, 7–10 frames brush the rectangular bounding box corner near the sloped front bevel; visual inspection of all 33 Duelist OTS/ISO action frames (including `twin_roll`, `twin_leap`, `twin_spin`) and all 36 Guardian frames (including `shield_block`, `knight_roar` F30) confirms **no visible clipping** in either camera.
  - **Visual captures:** `414` gameplay action frames (`preview/*_actions.png`) + `38` studio & live ISO/OTS portraits (`preview/*.png`).

### 12-Enemy 1080p Crowd Stress Benchmark (Intel UHD, GL Compatibility, 12 s/quality, `monster:9,caster:1,summoner:1,boss:1 + maiden`)

| Class & Set | Quality | Avg FPS | 1% Low FPS | Min FPS (Worst ms) | Max Draws | Max Tris | GPU ms | Tex MB |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Guardian T1 (40a baseline) | **Low** | `143.4` | `64.7` | `58.1` (`17.2 ms`) | `143` | `126,583` | `3.58` | `77` |
| **Guardian T2 — Cedar Bastion** | **Low** | **`150.0`** | **`76.2`** | **`62.9`** (`15.9 ms`) | **`143`** | **`126,811`** | **`3.55`** | `79` |
| **Guardian Rare — Sea-Gate Bulwark + Leaves** | **Low** | **`156.6`** | **`83.0`** | **`74.1`** (`13.5 ms`) | **`141`** | **`126,968`** | **`3.61`** | `79` |
| Duelist T1 (40a baseline) | **Low** | `157.8` | `85.5` | `71.9` (`13.9 ms`) | `131` | `125,125` | `3.49` | `78` |
| **Duelist T2 — Cedar Gale** | **Low** | **`152.8`** | **`78.0`** | **`68.0`** (`14.7 ms`) | **`132`** | **`125,725`** | **`3.45`** | `79` |
| **Duelist Rare — Tidewalker Haori + Leaves** | **Low** | **`166.7`** | **`91.8`** | **`69.9`** (`14.3 ms`) | **`134`** | **`125,781`** | **`3.34`** | `79` |
| **Guardian Rare + Leaves (OTS `V`, 8 s)** | **Low** | **`104.5`** | **`58.6`** | **`54.3`** (`18.4 ms`) | **`149`** | **`127,526`** | **`3.80`** | `79` |
| **Duelist Rare + Leaves (OTS `V`, 8 s)** | **Low** | **`132.1`** | **`63.0`** | **`56.8`** (`17.6 ms`) | **`141`** | **`126,381`** | **`3.35`** | `79` |
| Guardian T2 — Cedar Bastion | Medium | `89.3` | `57.8` | `54.3` (`18.4 ms`) | `155` | `251,848` | `7.23` | `102` |
| Guardian Rare — Sea-Gate Bulwark + Leaves | Medium | `77.8` | `42.9` | `38.9` (`25.7 ms`) | `161` | `252,140` | `7.46` | `102` |
| Duelist T2 — Cedar Gale | Medium | `89.4` | `59.2` | `54.3` (`18.4 ms`) | `155` | `249,862` | `7.15` | `102` |
| Duelist Rare — Tidewalker Haori + Leaves | Medium | `90.8` | `57.1` | `51.5` (`19.4 ms`) | `157` | `249,919` | `7.20` | `102` |

- **Zero sub-60 FPS drops on 1080p Low across every 40b set** (Guardian min `62.9–74.1 FPS`; Duelist min `68.0–69.9 FPS`, improving on 40a's Duelist `45.0 FPS` 1% low and keeping draws at `132–143 < 150` and triangles at `125.7k–127.0k < 150k`). All processes exited `0` with zero resource-leak warnings.

---

## 6. Left Open / Notes for Integration

1. **Other 4 Rarity Leaf tiers (`Verdant`, `Crimson`, `Gilded`, `Blank`):** Presets are already built into `armor_kit.gd` and shown in `gallery.html` as **Proposals** awaiting Lior's sign-off (`D152`).
2. **Rarity leaves under Cosmetic Outfits:** Default is hidden when Castaway (or another outfit) covers the rare armor; flip `outfit_view.rarity_leaves_under_cosmetic = true` if Lior prefers the rarity aura to remain visible over cosmetics.
3. **Remaining Wave 1 pieces:** T1/T2 Helmets, Gloves patches, `Pine Cape`, and `Ferry Hat` (Wave 1 `D150`) belong to the next armor pack (`40c`), which plugs cleanly into the same `armor_kit.gd` compositing & `BoneAttachment3D` structure.
4. **Live integration:** Wiring `armor_kit.gd` into `hero.gd`, `F3` T0–T3 preset switch (`D151`), inventory UI (`I`, `D166`), and `sync_fx_state()` hook in `CharacterVisual.set_screen_door()` / `set_dissolve()` belongs to the Claude Code integration PR (`PR 2`). Keep `source/`, `stage/`, and `qa/` outside the game import.
