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
- **Concept-image prompts (only if generating fresh variants instead of recolouring — `4` Nano Banana images: Caster front/back + Summoner front/back; unit cost `TBD`):**
  - *Caster — Front & Back (1:1 A-pose, flat neutral backdrop, hand-painted chibi RPG style matching `references/monster_front.jpeg`):* "Chibi hooded cultist spellcaster, 1.15 m proportions, oversized head with smooth matte white skull mask, dark charcoal bell-shaped hooded cloak with deep violet embroidered trim, no visible body or feet, chunky mitten hands, stylized hand-painted low-poly texture with flat painted colours and soft highlights, no baked harsh shadows, clean silhouette for isometric 2.5D game, front and back turnaround."
  - *Summoner — Front & Back (1:1 A-pose, flat neutral backdrop, matching `references/monster_front.jpeg`):* "Chibi hooded cultist summoner, 1.15 m proportions, oversized head with slightly cracked and soot-stained matte white skull mask, ash-charcoal bell-shaped hooded cloak with faded bone-and-aged-gold hem trim and short tattered ritual ribbons, no visible body or feet, chunky mitten hands posed to hold a small hanging iron incense censer, stylized hand-painted low-poly texture with flat painted colours and soft highlights, no baked harsh shadows, clean isometric 2.5D silhouette, front and back turnaround."
- **Estimated credits:**
  - **Lean (recolour + reuse rig + 2 clips on existing rig):** **`6` Meshy credits** (or **`36` Meshy credits** if generating 2 Meshy props at `15` each) + **`0` Nano Banana images**.
  - **Full separate meshes (not recommended):** `2 × 47 = 94` Meshy credits + **`4` Nano Banana images** (unit cost `TBD`).

---

## 2. Dungeon 1 Boss — Tall Bell-Cloak Warden *(Brief Only; Model Made Later)*

- **Role:** End boss of Dungeon 1 (`boss_dungeon_1`, larger masked cult figure, ~`1.8–2.1 m` tall so violet swipe and `3.5 m` red slam (`Proposal (Q11)`) read cleanly next to the `1.2 m` Knight). Name remains **Open**.
- **Triangle budget (`Proposal`):** `~10k–12k` tris (not set by design doc; stays within Hero `~12k` budget and keeps single-boss arena well under `150k`).
- **Selected visual look (`Decided (Lior, Dec 13, 07_wave2_review Q3)`):**
  - **Option A — The Tall Bell-Cloak Warden (Selected):** A `1.9 m` elongated chibi cultist wearing a cracked double-horned white skull mask, layered charcoal/crimson ceremonial robes with torn shrine ropes (`shimenawa`) draped across the shoulders, oversized dark mitten-gauntlets for heavy swipes and two-handed ground slams. Instant visual continuity with cultist packs and easiest to recolour/accessorize for Bosses 2 & 3. *(Brief only now; model is made later.)*
  - *(Historical unselected alternatives from review: Option B Lantern-Bearer Abbot; Option C Stacked-Mask Vessel.)*
- **Rig-family reconciliation ("one shared rig family"):**
  - **Route 1 — New Boss Mesh on Same 24-Bone Meshy Skeleton (`Decided (Lior, Dec 13, 07_wave2_review Q2)`):** A new `1.9 m` Tall Bell-Cloak Warden mesh rigged on a new Meshy rig using the **same 24-bone humanoid skeleton** counts as the design doc's "one shared rig family". Reuse clips from `monster.glb` where they transfer cleanly and generate only the clips that need boss weight (`30` mesh + `5` rig + up to `6 × 3 = 18` clips = **`53` Meshy credits max**, or less where `idle`/`walk`/`hurt`/`death` transfer cleanly; plus **`2` Nano Banana images** front + back, unit cost `TBD`). Bosses 2 and 3 reuse this boss rig with swapped mask/cloak textures + props (`0–30` Meshy credits each).
  - **Route 2 — Scaled & Re-Dressed `monster.glb` (`Proposal`, lower-cost alternative, not chosen):** Scale `monster.glb` (`~1.65×`), retexture cloak/mask + attach Blender horns/`shimenawa`, and generate only `2` new clips (`swipe_attack`, `red_slam`) on the existing rig (**`6` Meshy credits**, **`0` Nano Banana images**).
- **Concept-image prompt (Tall Bell-Cloak Warden, front & back — `2` Nano Banana images, unit cost `TBD`):**
  - "Chibi dark fantasy boss enemy for 2.5D isometric RPG (Lunarium style), ~1.9 m tall compared to 1.2 m knight, Tall Bell-Cloak Warden silhouette: elongated bell-shaped hooded cultist with a cracked double-horned matte white ceremonial skull mask, heavy charcoal-and-crimson layered ceremonial robes with torn shrine ropes (`shimenawa`) draped across the shoulders, oversized dark mitten-gauntlets for heavy swipes and two-handed ground slams, clean bold shapes readable from 30-degree isometric camera, hand-painted flat colours with soft highlights, no baked shadows, A-pose front and back views on neutral background."
- **Required clips (up to 6 clips):** `idle`, `walk`, `swipe_attack` (violet), `red_slam` (two-handed overhead leap/slam), `hurt` (`0.3 s` stagger), `death`.

---

## 3. Shrine Maiden Spirit (Dungeon 1 AI Healer Companion)

- **Role:** Immortal, untargetable shrine-maiden spirit (`comp_shrine_maiden`, name Open) who appears when the hero enters Dungeon 1 (`dungeon_1`). Floats/glides beside the Knight, casts periodic heals and cleanses burn.
- **Triangle budget (`Proposal`):** `~8k–10k` tris (`~1.15 m` chibi proportions matching Hero `1.2 m`; doc does not set a separate companion budget).
- **Concept-image prompt (front & back — `2` Nano Banana images, plus `1–2` 2D dialogue portraits `Proposal`; unit cost `TBD`):**
  - "Chibi ghostly Japanese shrine maiden spirit (`miko`) for a darker hand-painted 2.5D isometric RPG, 1.15 m chibi proportions, pale silver-blue translucent skin and soft white-and-faded-vermilion haori/hakama trailing softly at the hem, gentle grieving expression, holding a small paper-streamer wooden wand (`gohei`) or warm floating lantern charm, clean low-poly silhouette with painted flat colours and soft glow edges, A-pose front and back turnaround on neutral background."
- **Required clips (4 clips):** `idle_float`, `glide_follow`, `cast_heal` (gentle wand/hands raise), `cast_cleanse` (can reuse `cast_heal` with different VFX → 3 clips minimum!). *(No `hurt` or `death` clip needed since she cannot be targeted or die!)*
- **Rig reuse plan:** Needs her own mesh/rig (robed floating silhouette differs from the Knight's tunic/sword rig). Could be recoloured for any later shrine spirits at `0` Meshy credits.
- **Estimated credits:** Meshy: Mesh `30` + Auto-rig `5` + `3–4` clips (`9–12`) = **`44–47` Meshy credits**; Nano Banana: **`2` turnaround images + `1–2` portraits (`3–4` images total, unit cost `TBD`)**.

---

## 4. Old Haru (First NPC & Quest Giver; Merchant Role `Proposal`)

- **Role:** Enemy-free Hub shrine NPC (`npc_old_haru`): keeps the ferry ledger and fines the Knight for landing without a permit (design doc); running the first shop/merchant counter is a **`Proposal`** (Open in the design doc). Dry-humour visual contrast against the dusk island.
- **Triangle budget (`Proposal`):** `~8k` tris (`~1.1 m` slightly stooped chibi proportions) + `~1k` ledger prop (optional, or sculpted into mesh).
- **Concept-image prompt (front & back — `2` Nano Banana images, unit cost `TBD`):**
  - "Chibi elderly Japanese ferryman / dock-keeper NPC for a hand-painted 2.5D isometric RPG, 1.1 m chibi proportions, weathered warm-toned face with dry unimpressed expression, grey topknot or worn straw sedge hat slung on back, patched indigo-charcoal quilted coat (`hanten`) with faded amber sash, wooden sandals, clutching a thick paper ferry ledger under one arm, hand-painted flat colours with soft highlights, clean isometric silhouette, A-pose front and back turnaround on neutral background."
- **Required clips (2–3 clips):** `idle` (ledger check / breathing), `talk_gesture` (dry hand wave / ledger tap), optional `shop_nod`. *(Never fights, walks, or dies.)*
- **Rig reuse plan:** Static Hub NPC; `idle` + `talk` only. Also requires **2D dialogue portraits** (Nano Banana, unit cost `TBD`) for **Old Haru** (`2` images: dry/deadpan + quiet/serious) and **The Knight** (`2` images: calm + guarded).
- **Estimated credits:** Meshy: Mesh `30` + Auto-rig `5` + `2` clips (`6`) = **`41` Meshy credits**; Nano Banana: **`2` turnaround images + `4` portraits (Haru × 2, Knight × 2) = `6` images** (unit cost `TBD`).

---

## 5. Dusk Floor Texture & Painted Backdrop (`config/assets.cfg` `[environment]`)

- **Role:** Replaces the current bright pale sandstone grid and lavender gradient (Phase 2 dark look pass, Plan row 9). Uses `0` Meshy credits; requires **`2` Nano Banana images** (unit cost `TBD`, requires user approval before spending) + seamless tile cleanup.
- **Specs & Readability rule:** Walkable floors must stay **clean, low-noise, and mid-dark** so charcoal-clad characters, white skull masks, crimson scarf, violet sectors, and red rings pop clearly at 30° isometric view.
- **Dusk Floor Texture prompt (`floor_texture` — seamless 1024×1024 tileable):**
  - "Seamless top-down tileable hand-painted game floor texture for a 2.5D isometric RPG (Lunarium style), muted dusk slate-grey and weathered mossy flagstone with faint warm-ochre dust in shallow joints, very low surface noise, soft painterly brushstrokes, no harsh dark cracks or high-contrast clutter, desaturated cool dusk tones so red and violet combat effects read clearly on top."
- **Dusk Backdrop prompt (`backdrop_texture` — 1920×1080 painterly sky/horizon):**
  - "Hand-painted 2.5D RPG sky and distant island backdrop at permanent dusk, deep muted indigo-plum upper sky fading into smoky slate-violet mist near the horizon, distant soft silhouettes of Japanese cedar ridges and a faint torii gate in fog, subtle warm lantern-amber glow along the lower-left edge only, painterly gouache brushwork, calm atmospheric background that never competes with foreground characters."
- **Estimated credits:** **`0` Meshy credits**; **`2` Nano Banana images** (floor + backdrop; unit cost `TBD`).

---

## Credit Summary Tables (All Unspent — Requires User Confirmation)

### A. Meshy 3D Credits

| Asset | Strategy | Mesh | Rig | Clips | Props | Total Meshy Credits |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Caster & Summoner Cultists | **Lean (`Proposal`):** recolour `monster.glb` + reuse rig + 2 cast clips | `0` | `0` | `6` (`2×3`) | `0` (Blender) / `30` (2 Meshy props) | **`6`** *(or `36` with Meshy props)* |
| Dungeon 1 Boss *(made later)* | **Route 1 (`Decided Q2 & Q3`):** Tall Bell-Cloak Warden, new mesh on same 24-bone Meshy skeleton (counts as shared rig family) + up to 6 clips | `30` | `5` | `18` (`6×3` max; fewer if clips transfer) | `0` | **`53`** *(max; Route 2 alt = `6`)* |
| Shrine Maiden Spirit | New floating healer mesh + rig + 3–4 clips | `30` | `5` | `9–12` | `0` | **`44–47`** |
| Old Haru | New Hub NPC mesh + rig + 2 clips | `30` | `5` | `6` (`2×3`) | `0` | **`41`** |
| Dusk Floor, Backdrop & 2D Portraits | 2D Nano Banana assets (no Meshy) | `0` | `0` | `0` | `0` | **`0`** |
| **Total (Lean Recommended)** | **Maximizes rig reuse (Route 1 Boss)** | **`90`** | **`15`** | **`39–42`** | **`0`** | **`144–147` Meshy credits** |
| **Total (With 2 Meshy Cultist Props)** | **If props generated in Meshy** | **`90`** | **`15`** | **`39–42`** | **`30`** | **`174–177` Meshy credits** |

### B. Nano Banana 2D Image Budget (Unit Credit Cost `TBD` — Requires User Approval)

| Asset / Group | Itemised Images | Image Count (Lean) | Image Count (With Fresh Cultists) | Est. Credit Cost |
| --- | --- | ---: | ---: | --- |
| Caster & Summoner concepts | Front + back turnaround per role *(skipped on Lean recolour path)* | `0` | `4` (`2 + 2`) | `TBD` (`count × unit_cost`) |
| Dungeon 1 Boss (Tall Bell-Cloak Warden) *(made later)* | Front + back A-pose concept turnaround | `2` | `2` | `TBD` |
| Shrine Maiden Spirit | Front + back concept turnaround (`2`) + dialogue portraits (`1–2`, `Proposal`) | `3–4` | `3–4` | `TBD` |
| Old Haru | Front + back concept turnaround (`2`) + dialogue portraits (`2`: dry, quiet) | `4` | `4` | `TBD` |
| The Knight (dialogue portraits) | `2` 2D portraits (calm, guarded) | `2` | `2` | `TBD` |
| Environment (Phase 2 dark look pass) | Dusk floor texture (`1`) + dusk painted backdrop (`1`) | `2` | `2` | `TBD` |
| **Total Nano Banana Images** | **All 2D concept art, portraits & environment textures** | **`13–14` images** | **`17–18` images** | **`TBD` (confirm unit cost before any spend)** |

*Reminder: Nothing has been generated. Every Meshy and Nano Banana spend will be confirmed with the user before executing (max 3 retries per asset).*

---

## Changelog

- **2026-12-13 (Wave 2 fixes S1–S5 + Lior Q2 & Q3 from `07_wave2_review.md`):** Reconciled Dungeon 1 Boss with the "one shared rig family" rule and documented both Route 1 (`Decided (Lior, Dec 13, 07_wave2_review Q2)`) and Route 2 (`Proposal`) with costs (S1); locked Boss 1 brief to Tall Bell-Cloak Warden (`Decided (Lior, Dec 13, 07_wave2_review Q3)`, model made later); itemised every Nano Banana 2D image (turnarounds, portraits, floor, backdrop) with totals (`13–14` lean / `17–18` full) and `TBD` unit cost (S2); added Summoner front/back concept prompt (S3); marked Old Haru's merchant role as `Proposal` (S4); marked `3.5 m` red-slam radius (`Proposal (Q11)`) and Boss / Maiden / Haru triangle budgets as `Proposal` (S5).
