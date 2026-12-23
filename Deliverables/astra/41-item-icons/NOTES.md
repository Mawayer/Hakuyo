# Hakuyō · 41 · Dusk Coast item icons

[Gallery](gallery.html) · [Item ID and file list](items.csv) · [Atlas](atlas.png) · [JSON regions](atlas.json)

**79 item illustrations and 9 overlays** in [128 px](png/128/) and [64 px](png/64/), totaling 176 transparent RGBA PNGs plus one atlas. Open the gallery locally. The first two trays show every asset at 32 px. Click a slot to compare 32, 64 and 128 px on parchment and dark leather. The size buttons filter the comparisons. The frame and quest controls preview removable layers.

| Set | Count | Coverage |
| --- | ---: | --- |
| Consumables | 6 | Three HP potions, Seafoam Draught, Salted Pine Skewer, Checkpoint Scroll |
| Materials and salvage | 11 | Dusk Sage, Pine Wood, Basalt Ore, Sea-Salt Resin, Pale Ash Pinch, Crab Carapace, Shrine-Iron Ingot, Salt-Worn Buckle, Charred Bead, Censer Link, Tide-Etched Shard |
| Quest and archive | 8 | Ferry Tag, First Readable Leaf, Cargo Crate, Indigo Wave Cloth, Brass Offering Bell, Torn Ledger Page, Censer Shard, Warden Cord |
| Money and storage | 5 | Ordinary coin, boss coin, Ferry Satchel, Cedar Pack, Keeper’s Trunk |
| Armor | 26 | Guardian and Duelist Helmet, Armor, Gloves and Boots across T1–T3 plus Sea-Gate Bulwark and Tidewalker Haori |
| Weapons and Secondary | 14 | Three tiers each of pikes, twin blades, kites and charms plus Tidecrest and Frostleaf |
| Wardrobe | 7 | Pine Cape, Ferry Hat, Woven Rain Kasa, Dockworker Mantle, Shrine-Keeper’s Coat, Dusk Outfit, Seam Weapon Skin |
| Later boss examples | 2 | Lantern Abbot helmet and Many-Masked gloves, separated in the gallery as future rewards |

## Design and use

Pack 37’s ink edges, warm highlights and broad facets sit against Pack 38’s bronze and leather. The bottles progress from narrow to round to broad and armored. One, two and three ivory insets survive the size change and grayscale. Seafoam has a triangular body and leaf. The ledger, ferry stamp and sea-gate bell draw on the world and lore chapters. No key cap, count or rarity is baked into an item.

- At 32 px sample the 64 px file. At 64 and 128 use the matching file. The atlas is **1360 × 1224**, ten columns by nine rows, 136 px pitch, four transparent pixels per side. Each map entry gives top-left pixel coordinates and a 128 × 128 region. Use the listed rectangle directly. The final two cells are empty.
- For a framed slot, center the item at 82% of slot width and height. Place the full-size transparent frame over it. Common, Uncommon and Rare correspond to Blank, Verdant and Amber. One, two or three top diamonds and changing corner shapes reinforce color. The upper-right leaf is part of each frame. Five separate leaf badges also cover Crimson and Gilded for the plan’s full palette. Use those on unframed art.
- The full-cell `marker_quest` draws a small upper-left pennant. Gate it by quest state. The gallery marks all eight quest and archive entries for review. Keep the lower right available for a stack count. The bell-stamped boss coin distinguishes the reward source without introducing a second wallet.

## ID status and scope

The source is `Deliverables/design/world-systems/plan.md`, especially §§1–6, 9–11 and 14. The repository keeps the requested bible in [Deliverables/design/game-bible](https://github.com/Mawayer/Hakuyo/tree/1c595ff37bcb856961fe293a1502097e6223e33b/Deliverables/design/game-bible), chapters 01, 02 and 09. Pack 39 informed the weapon silhouettes. The gallery uses Pack 38’s Bitter under the [SIL OFL](font/OFL.txt).

**Open mapping issue.** The plan gives 18 literal item IDs. All are preserved. The other 61 item filenames have proposed IDs, including `pot_hp_medium`. The CSV and JSON mark these as `proposed` so they can be matched to the eventual catalog. For the sample `gear_t1_gloves.png` field, use the actual item ID `arm_t1_guardian_gloves.png`. One armor icon covers the entire outfit. Woven Kasa and Woven Rain Kasa are one item. The three bag upgrades each have their own icon. Later shop tiers and named future rewards are included for completeness. Unnamed future loot pools, world interactables and services have no individual item definitions.

## Checks

Verified both resolutions, alpha, uniqueness, 88 atlas regions, gutters, file mapping and the 18 plan IDs. Reviewed the two inventory backgrounds and frame combinations. Chrome tests covered 528 comparison samples, filters, overlay selection and widths from 320 to 1920 px. The gallery runs without a server. No Godot tests or game integration were performed.

The editable drawing source is `source/draw.cjs` and the gallery template is `source/gallery.in`. To regenerate inside a copy of this pack, run `node source/draw.cjs` with Sharp 0.35.5 available. `python -B source/check.py` uses Pillow and NumPy for asset checks.

