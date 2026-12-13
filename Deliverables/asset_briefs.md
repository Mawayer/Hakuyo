# Asset Briefs — Next Phase Checklist (Task 10)

> **NO GENERATION PERFORMED:** Nothing in this document has been generated, downloaded, or added to the game. **Zero Meshy credits and zero Nano Banana credits have been spent.** Every spend below requires the user's explicit confirmation before execution (max 3 retries per asset per project rules).

Reference budgets (`docs/Hakuyo-game-design.md`): total scene `< 150` draw calls and `< 150k` triangles; Hero `~12k` tris (`1.2 m`), Monster `~8k` tris (`1.15 m`), Props `~2k` tris. Past credit costs (`assets/SOURCES.md` & `docs/Hakuyo-project-plan.md`): Meshy mesh `30`, auto-rig `5`, animation clip `3` each (typical new rigged 4-clip monster = `47` credits), prop mesh `15` (`5 + 10` preview/refine). Existing spend logged in `assets/SOURCES.md`: `301` credits.

---

## 1. Ranged Caster & Summoner Cultists (Rig Reuse — Zero-Mesh Path Recommended)

- **Role:** Area 1–3 ranged bolt caster (`mon_cultist_caster_*`) and minion summoner (`mon_cultist_summoner_*`). Design doc specifies *"same masked family as the boss; one shared rig and mask set recoloured per role."*
- **Triangle budget:** `~8k` tris each (reuses `monster.glb`'s `~8k` mesh + optional `~1.5–2k` staff/censer prop).
- **Rig reuse & recolour plan (Recommended — Lean):**
  - Reuse `assets/characters/monster/monster.glb` (24-bone Meshy rig + existing `idle`, `walk`, `run`, `hurt`, `death` clips).
  - Differentiate roles in **Blender / Godot shader** at **0 Meshy mesh/rig credits**:
    - **Caster:** Recolour cloak trim from crimson to deep **violet-indigo**, add subtle violet emissive rim on mask eyes/cuffs; optionally attach a `~1.5k` twisted ritual staff prop (`15` credits if Meshy, or simple Blender prop `0` credits).
    - **Summoner:** Recolour cloak to **ash-charcoal with pale bone/gold-faded trim**, tint skull mask slightly cracked/sooty; attach a `~1.5k` hanging incense lantern/censer prop.
    - **Tier B & C variants (Areas 2–3):** Pure palette/trim swaps in Godot toon shader (`0` credits).
    - **Summoner Minions (`mon_cultist_minion_*`):** Scaled-down `0.65×` translucent violet-tinted `monster.glb` silhouette (`0` credits).
- **Required clips:** Existing `idle`, `walk`, `run`, `hurt`, `death` reused from `monster.glb`; need **2 new clips** on the existing monster rig (`cast_bolt` for caster, `summon_rite` for summoner) → `2 × 3 = 6` credits!
- **Concept-image prompt (only if generating a fresh variant instead of recolouring):**
  - *Front & Back (1:1 A-pose, flat neutral backdrop, hand-painted chibi RPG style matching `references/monster_front.jpeg`):* "Chibi hooded cultist spellcaster, 1.15 m proportions, oversized head with smooth matte white skull mask, dark charcoal bell-shaped hooded cloak with deep violet embroidered trim, no visible body or feet, chunky mitten hands, stylized hand-painted low-poly texture with flat painted colours and soft highlights, no baked harsh shadows, clean silhouette for isometric 2.5D game, front and back turnaround."
- **Estimated Meshy credits:**
  - **Lean (recolour + reuse rig + 2 clips on existing rig):** **`6` credits** (or **`36` credits** if generating 2 Meshy props at `15` each).
  - **Full separate meshes (not recommended):** `2 × 47 = 94` credits.

---

## 2. Dungeon 1 Boss *(Look is Open — 3 Options for User Decision)*

- **Role:** End boss of Dungeon 1 (`boss_dungeon_1`, larger masked cult figure, ~`1.8–2.1 m` tall so violet swipe and `3.5 m` red slam read cleanly next to the `1.2 m` Knight).
- **Triangle budget:** `~10k–12k` tris (within hero budget; single boss in arena keeps total well under 150k).
- **Three visual options (user decides; nothing locked):**
  - **Option A — The Tall Bell-Cloak Warden (closest to existing cultist family):** A `1.9 m` elongated chibi cultist wearing a cracked double-horned white skull mask, layered charcoal/crimson ceremonial robes with torn shrine ropes (`shimenawa`) draped across the shoulders, oversized dark mitten-gauntlets for heavy swipes and two-handed ground slams. *Pros:* Instant visual continuity with cultist packs; easiest to recolour/accessorize for Bosses 2 & 3.
  - **Option B — The Lantern-Bearer Abbot (dusk-shrine contrast):** A `2.0 m` broad-shouldered masked cult figure carrying a corrupted iron shrine lantern/bell-staff whose flame shifts violet (blockable sweeps) and raw crimson (unblockable ground slam). *Pros:* Weapon silhouette telegraphs attack reach and colour rule diegetically.
  - **Option C — The Stacked-Mask Vessel (eerie & slightly absurd chibi tone):** A `1.85 m` wide bell-shaped cloaked figure ringed with floating broken white masks around a tall central lacquered skull mask, slamming both sleeved arms into the cave floor. *Pros:* Strong eerie/chibi personality; masks can crack visually at low HP later.
- **Concept-image prompt (template for chosen option, front & back):**
  - "Chibi dark fantasy boss enemy for 2.5D isometric RPG (Lunarium style), ~1.9 m tall compared to 1.2 m knight, [Option A/B/C silhouette], matte white ceremonial skull mask with fine cracks, heavy charcoal-and-crimson layered hooded cloak, clean bold shapes readable from 30-degree isometric camera, hand-painted flat colours with soft highlights, no baked shadows, A-pose front and back views on neutral background."
- **Required clips (6 clips):** `idle`, `walk`, `swipe_attack` (violet), `red_slam` (two-handed overhead leap/slam), `hurt` (`0.3 s` stagger), `death`.
- **Rig reuse plan:** Rigged once (`30` mesh + `5` rig + `6×3 = 18` clips = **`53` credits**). Bosses 2 and 3 can reuse this boss rig with swapped mask/cloak textures + props (`0–30` credits each) or custom meshes later if approved.

---

## 3. Shrine Maiden Spirit (Dungeon 1 AI Healer Companion)

- **Role:** Immortal, untargetable shrine-maiden spirit bound to `shrine_dungeon_1` (`comp_shrine_maiden`, name Open). Floats/glides beside the Knight, casts periodic heals and cleanses burn.
- **Triangle budget:** `~8k–10k` tris (`~1.15 m` chibi proportions matching Hero `1.2 m`).
- **Concept-image prompt (front & back):**
  - "Chibi ghostly Japanese shrine maiden spirit (`miko`) for a darker hand-painted 2.5D isometric RPG, 1.15 m chibi proportions, pale silver-blue translucent skin and soft white-and-faded-vermilion haori/hakama trailing softly at the hem, gentle grieving expression, holding a small paper-streamer wooden wand (`gohei`) or warm floating lantern charm, clean low-poly silhouette with painted flat colours and soft glow edges, A-pose front and back turnaround on neutral background."
- **Required clips (4 clips):** `idle_float`, `glide_follow`, `cast_heal` (gentle wand/hands raise), `cast_cleanse` (can reuse `cast_heal` with different VFX → 3 clips minimum!). *(No `hurt` or `death` clip needed since she cannot be targeted or die!)*
- **Rig reuse plan:** Needs her own mesh/rig (robed floating silhouette differs from the Knight's tunic/sword rig). Could be recoloured for any later shrine spirits at `0` credits.
- **Estimated Meshy credits:** Mesh `30` + Auto-rig `5` + `3–4` clips (`9–12`) = **`44–47` credits**.

---

## 4. Old Haru (First NPC, Merchant & Quest Giver)

- **Role:** Enemy-free Hub shrine NPC (`npc_old_haru`): keeps the ferry ledger, fines the Knight for landing without a permit, runs the first shop. Dry-humour visual contrast against the dusk island.
- **Triangle budget:** `~8k` tris (`~1.1 m` slightly stooped chibi proportions) + `~1k` ledger prop (optional, or sculpted into mesh).
- **Concept-image prompt (front & back):**
  - "Chibi elderly Japanese ferryman / dock-keeper NPC for a hand-painted 2.5D isometric RPG, 1.1 m chibi proportions, weathered warm-toned face with dry unimpressed expression, grey topknot or worn straw sedge hat slung on back, patched indigo-charcoal quilted coat (`hanten`) with faded amber sash, wooden sandals, clutching a thick paper ferry ledger under one arm, hand-painted flat colours with soft highlights, clean isometric silhouette, A-pose front and back turnaround on neutral background."
- **Required clips (2–3 clips):** `idle` (ledger check / breathing), `talk_gesture` (dry hand wave / ledger tap), optional `shop_nod`. *(Never fights, walks, or dies.)*
- **Rig reuse plan:** Static Hub NPC; `idle` + `talk` only. Also requires **2D dialogue portraits** (Nano Banana, 0 Meshy credits) for **Old Haru** (dry/deadpan + quiet/serious) and **The Knight** (calm + guarded).
- **Estimated Meshy credits:** Mesh `30` + Auto-rig `5` + `2` clips (`6`) = **`41` credits**.

---

## 5. Dusk Floor Texture & Painted Backdrop (`config/assets.cfg` `[environment]`)

- **Role:** Replaces the current bright pale sandstone grid and lavender gradient (Phase 2 dark look pass, Plan row 9). Zero Meshy credits (Nano Banana 2D generation + seamless tile cleanup).
- **Specs & Readability rule:** Walkable floors must stay **clean, low-noise, and mid-dark** so charcoal-clad characters, white skull masks, crimson scarf, violet sectors, and red rings pop clearly at 30° isometric view.
- **Dusk Floor Texture prompt (`floor_texture` — seamless 1024×1024 tileable):**
  - "Seamless top-down tileable hand-painted game floor texture for a 2.5D isometric RPG (Lunarium style), muted dusk slate-grey and weathered mossy flagstone with faint warm-ochre dust in shallow joints, very low surface noise, soft painterly brushstrokes, no harsh dark cracks or high-contrast clutter, desaturated cool dusk tones so red and violet combat effects read clearly on top."
- **Dusk Backdrop prompt (`backdrop_texture` — 1920×1080 painterly sky/horizon):**
  - "Hand-painted 2.5D RPG sky and distant island backdrop at permanent dusk, deep muted indigo-plum upper sky fading into smoky slate-violet mist near the horizon, distant soft silhouettes of Japanese cedar ridges and a faint torii gate in fog, subtle warm lantern-amber glow along the lower-left edge only, painterly gouache brushwork, calm atmospheric background that never competes with foreground characters."
- **Estimated Meshy credits:** **`0` Meshy credits** (2 Nano Banana images + 2D portraits for Knight & Old Haru).

---

## Credit Summary Table (All Unspent — Requires User Confirmation)

| Asset | Strategy | Mesh | Rig | Clips | Props | Total Meshy Credits |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Caster & Summoner Cultists | **Lean (recommended):** recolour `monster.glb` + reuse rig + 2 cast clips | `0` | `0` | `6` (`2×3`) | `0` (Blender) / `30` (2 Meshy props) | **`6`** *(or `36` with Meshy props)* |
| Dungeon 1 Boss | New larger boss mesh + rig + 6 clips (reused for Bosses 2–3) | `30` | `5` | `18` (`6×3`) | `0` | **`53`** |
| Shrine Maiden Spirit | New floating healer mesh + rig + 3–4 clips | `30` | `5` | `9–12` | `0` | **`44–47`** |
| Old Haru | New Hub NPC mesh + rig + 2 clips | `30` | `5` | `6` (`2×3`) | `0` | **`41`** |
| Dusk Floor, Backdrop & 2D Portraits | Nano Banana 2D images (no Meshy) | `0` | `0` | `0` | `0` | **`0`** |
| **Total (Lean Recommended)** | **Maximizes rig reuse** | **`90`** | **`15`** | **`39–42`** | **`0`** | **`144–147` credits** |
| **Total (With 2 Meshy Cultist Props)** | **If props generated in Meshy** | **`90`** | **`15`** | **`39–42`** | **`30`** | **`174–177` credits** |

*Reminder: Nothing has been generated. Each individual Meshy job will be confirmed with the user before spending any credits (max 3 retries per asset).*
