# Chapter 1 Armor, Gear & Cosmetics Plan

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-22
- **Status:** Design plan only — **no game code edited, no `git` run, no Godot launched, zero Meshy credits spent.**
- **Canon & codebase sources read:** `Deliverables/design/game-bible/` (`03-classes-and-skills.md`, `04-combat-systems.md`, `05-progression.md`, `09-art-and-design-system.md`, `10-animation.md`, `13-open-questions.md`), `Deliverables/design/progression/plan.md`, `Deliverables/design/ch1-quests/design.md`, `docs/DECISIONS.md` (`D104–D140`), `AntigravityInbox/04_decisions.md` (`D1–D103`), `docs/Hakuyo-game-design.md`, `docs/PERF_BUDGET.md`, `scripts/core/equipment.gd`, `scripts/core/game.gd`, `scripts/core/combat_tuning.gd`, `config/tuning.tres`, `config/assets.cfg`, `scripts/actors/hero.gd`, `scripts/actors/character_visual.gd`, `scripts/actors/combat_math.gd`, `shaders/toon.gdshader`, `shaders/outline.gdshader`, `tools/perf/model_report.gd`, and `assets/characters/hero/hero.glb` (glTF structure).
- **Canon evolution note:** Early decision `D5` said *"Only the weapon and shield change the hero's model"* and `D7`/`D59` limited fashion strictly to 4 quest/boss items. This plan proposes upgrading armor onto the hero model cleanly within `docs/PERF_BUDGET.md` and integrating armor/cosmetics with the approved weapon progression (`Deliverables/design/progression/plan.md`) and boss-chest rule (`05-progression.md:71–89`). Every place that updates an earlier decision is flagged in **§9 Open Points**.

---

## 1. Two Separate Layers: Gear vs. Cosmetics

Hakuyō uses **two strictly separated equipment layers**, shown as two tabs (**Gear** and **Cosmetics**) on the Equipment screen (`I`):

| Property | Gear Layer (Stats + Real Look) | Cosmetics Layer (Fashion Overlay) |
| --- | --- | --- |
| **Purpose** | What the Ward actually wears in combat | Pure visual styling |
| **Stats & Kintsugi** | Grants **100%** of combat stats (HP, Defense, Crit Rate, Crit Damage, MP, Guard Meter, weapon hit) and holds Rarity / Kintsugi mends | **Zero stats, zero affixes, zero mends — ever** |
| **Visual Priority** | **Rendered on the hero model whenever the matching Cosmetic slot is empty** | **Always renders over the real Gear when equipped**, cleanly hiding/replacing the underlying gear piece so the two never clip |
| **Unequip Behavior** | Unequipping a gear slot removes its stats and reverts that body zone to the Ward's base castaway outfit (`hero.glb` default) | **Unequipping a cosmetic immediately reveals the real equipped Gear underneath** (no "wardrobe lock" or fee to toggle off) |
| **Inventory Storage** | Gear items live in the shared bag (`20 → 29` slots) until equipped | Unlocked cosmetics live in a dedicated **Wardrobe tab** (`0` bag slots consumed, permanent account/save unlocks — duplicates never clog inventory) |

### Exact Layer Override Rules
1. **Cosmetic Head / Hat** overrides **Gear Helmet** (see §6 for exact **Show/Hide Helmet** toggle interaction).
2. **Cosmetic Outfit** (full-body look, e.g., `Dusk Outfit`) overrides **Gear Chest**, **Gear Gloves**, and **Gear Boots** visuals together (and hides Chest pauldrons/bracers unless the outfit defines its own), while leaving Head, Cape, Weapon, and Shield independent.
3. **Cosmetic Cape** sits in an independent back-overlay slot (`Spine`). It has no competing Gear stat slot, so equipping/unequipping it never hides armor — it only triggers a small `-3 cm` stowed-weapon back offset so weapons sit outside the cloak.
4. **Cosmetic Weapon Skin** overrides the equipped Weapon's mesh/albedo (and optionally its visual tier tint, e.g., `Frostleaf`, `Tidecrest`, `Seam Weapon Skin`) while preserving **100%** of the real weapon's stats, hitboxes (`blade_base_local` / `blade_tip_local`), and reach.
5. **Cosmetic Shield Skin** *(Guardian only, optional future slot)* overrides the Kite Shield's mesh/albedo without altering Guard Meter size or block arc.

---

## 2. Slot Layout — Small by Design for a Chibi 2.5D Game

### Active Chapter 1 Gear Slots: **6 Total** (`4` Armor + `2` Combat Hands)

| # | Gear Slot | Visible on Hero Model? | Role in Chapter 1 |
| :-: | --- | --- | --- |
| 1 | **Weapon** | **Yes** (`RightHand` + `LeftHand` for Duelist) | Already planned — Pike (Guardian) or Twin Blades (Duelist) |
| 2 | **Offhand** | **Guardian: Yes** (`LeftHand` Kite Shield) · **Duelist: No** (Charm) | Already planned (`D130`) — Kite Shield (Guardian) or buyable Offhand Charm (Duelist) for 6-slot parity |
| 3 | **Helmet** | **Yes** (`Head` attachment, toggleable) | High-visibility chibi silhouette (~35% of hero height) + Defense / MP & Crit |
| 4 | **Chest** | **Yes** (body texture + `LeftShoulder`/`RightShoulder` pauldrons) | Core torso silhouette (~35% of hero height) + primary HP & Defense anchor |
| 5 | **Gloves** | **Subtle** (body texture hand/wrist wraps; optional `ForeArm` bracers at T3) | Precision & offensive stat slot (Crit Rate / Crit Damage) |
| 6 | **Boots** | **Subtle** (body texture boots/greaves; optional `Leg` shin plates at T3 Guardian) | Grounded HP + secondary class stat (no raw move-speed bloat) |

### Active Chapter 1 Cosmetic Slots: **4 Core** (+1 Later)
- **Hat / Head**, **Outfit (Body)**, **Cape (Back)**, **Weapon Skin** *(matches `D59`)* — plus **Shield Skin** (Guardian only, ready in data, first skins arrive later). No separate cosmetic Gloves/Boots slots in Chapter 1.

### Why Keep Slots This Small for Chibi 2.5D?
1. **118-pixel screen readability (`docs/Hakuyo-game-design.md:474`, `09-art-and-design-system.md:21`):** At `1.20 m` chibi proportions in the default isometric camera, **Head (~35% of height), Torso/Shoulders (~35%), and Weapons/Shield** carry ~85% of the silhouette. Splitting torso into Shoulder + Chest + Belt + Legs + Wrists + Rings creates tiny 4-pixel slots the player cannot even see in combat.
2. **No invisible filler slots in Chapter 1 (updates `D5`):** Replacing `D5`'s invisible `Ring 1` with **Gloves** keeps the **exact 6-slot Chapter 1 economy** (`4` armor slots × `25 / 80 / 250` coins = `1,370` coins, matching `progression/plan.md §4` to the exact coin!) while ensuring every single slot is a tangible, intuitive piece of armor. Jewelry (**Necklace, 2 Rings**) stays reserved in the schema for **Chapter 2+ (Levels 11–50)** when accessory depth is wanted.
3. **Budget & pipeline discipline (`docs/PERF_BUDGET.md`):** Fewer visible slots mean at most **3 active rigid attachments** on the hero (`Head`, `Shoulders`, `Cape` — `<= +3` draw calls on Low) and a lean first art wave instead of 40+ tiny meshes.
4. **Protects combat rules:** Keeping **Boots** off raw movement speed protects `D121` (`2.1 m/s` combat / `3.4 m/s` OOC) and Boss 1's `4.42 m` Crimson Bell Slam dodge contract (`D119`: escaping on foot from melee must stay impossible so Space/Guard remains meaningful).

---

## 3. Armor Progression Ladder, Boss Chests & Plain-to-Brighter Curve

Armor progression locks directly onto the approved weapon tiers (`Deliverables/design/progression/plan.md` & `05-progression.md`):

| Stage / Tier | Levels | Unlock Beat | How Acquired | Coin Cost per Armor Slot | Kintsugi Cap (`D87`/`D130`) | Visual Step-Up (Plain → Brighter → Radiant) |
| --- | :-: | --- | --- | ---: | :-: | --- |
| **Stage 0: Castaway** | `1` | Game start (Shipwreck Beach → Q1) | Base hero outfit (all 4 armor slots empty) | `0` | `0` | Plain weathered ivory surcoat, indigo pants, tan leather boots, **crimson scarf** (`D85`). Zero armor plates. |
| **Tier 1: Driftwood** | `1–4` | **Quest 2** (Pine Shore Shrine class lock, `D116`/`D129`) | **2 free Verdant pieces** from Area 1 story (`Q2` Boots, `Q3` Gloves — `D67`/`D88`); **Old Haru** sells Helmet & Chest (`25` coins each); Tier A mobs (`3%`) & ordinary chests drop Blank/Verdant/Amber | **`25`** *(Offhand: Shield free / Charm `40`)* | **`1`** (`6` coins = `25%`) | **Plain / Humble:** matte driftwood-brown leather, dull hammered iron rivets, raw hemp ties, muted slate-indigo cloth. Zero glow, zero gold inlay. |
| **Tier 2: Cedar** | `4–7` | **Boss 1 (Bell Warden)** clear / Level 4 (Area 2 opens) | **Old Haru** stocks full T2 Cedar set (`80` coins/slot); Boss 1 first-clear chest guarantees `1× Amber+` T2 piece; Area 2 Tier B mobs (`4%`) & ordinary dungeon chests | **`80`** *(Offhand: Shield awakens / Charm `130`)* | **`2`** (carry #1 + `40` coins = `50%`) | **Brighter Martial:** warm lacquered cedar plates, brushed steel edges, clear class trims matching Astra 37 icons — **oxblood & bronze** (Guardian) or **coastal blue & silver-white** (Duelist). |
| **Tier 2+ Rare Boss Drop** | `4–7+` | **Tide Cave Boss 1 Chest** (every clear — Easy & Hard) | **Boss Chest rare roll** with openly shown odds & pity (class-filtered; independent of weapon roll). Unlocks wardrobe look + reforgeable to T3! | **`0`** *(drop; dupes = `+40` coins)* | **`2`** *(upgradable to `3`)* | **Signature Prestige:** polished sea-steel & glacier-silver accents — **Sea-Gate Bulwark** (Guardian Chest) / **Tidewalker Haori** (Duelist Chest), visually matching `Tidecrest Pike` & `Frostleaf`! |
| **Tier 3: Shrine-Iron** | `7–10` | **Level 7** (Area 3: Torii Heights) | **Old Haru** sells T3 (`250` coins/slot) **OR reforges** your current T2 / Rare T2+ piece for the same **`250` coins**, **carrying forward Kintsugi mends (`1 → 2 → 3`)** and preserving rare drop looks! | **`250`** *(Offhand: `400`)* | **`3`** (carry #1–#2 + `250` coins = `100%` → **Gilded Passive**) | **Radiant Kintsugi Peak:** darkened forged shrine-iron laced with luminous **Kintsugi gold (`#FFD65A`)** veins & pale-gold trim (`#FFF5C2`). Reads vividly on the dusk floor without touching enemy violet or red. |

### Boss Chest Rules (Every Clear — Shown Odds & Pity)
Matches `05-progression.md:71–89` (Dec 22 rule: every boss spawns a reward chest on every clear; zero hidden odds, zero real money):

- **First Clear (Bigger Chest):** Guaranteed `1× Amber-or-better` gear item (`D66`) + `1× Large HP Potion` + Boss Coins (`120` D1 / `220` D2 / `400` D3) + First-clear cosmetic where assigned (`Dusk Outfit` D2, `Seam Weapon Skin` D3) + **Rare Signature Weapon Roll** + **Rare Signature Armor Roll**.
- **Repeat Clears (Small Chest):** Boss Coins (`120` Easy / `180` Hard in Tide Cave, `D126`) + **Rare Signature Weapon Roll** + **Rare Signature Armor Roll**.
- **Open Odds Display:** Inspecting/opening the chest shows each rare item's icon, current percentage (including accumulated pity), and exact clears left until guarantee (e.g., `"Tidewalker Haori — 15% (Guaranteed in 7 clears)"`).

#### Boss 1 (*The Bell Warden*) Rare Armor Drop Odds & Pity *(Proposal)*

| Difficulty | Rare Armor Piece (Class-Filtered, Amber, 2 Affixes) | Base Drop Rate | Shown Pity per Miss | Guaranteed By Clear | Duplicate Salvage |
| --- | --- | :---: | :---: | :---: | :---: |
| **Tide Cave Easy** | **Sea-Gate Bulwark** *(Guardian Chest)* / **Tidewalker Haori** *(Duelist Chest)* | **`10%`** | **`+5%`** | **8th clear** *(worst case)* | `+40` coins |
| **Tide Cave Hard** | *(Same — independent roll from `Frostleaf`/`Tidecrest` weapon roll)* | **`25%`** | **`+12.5%`** | **4th clear** *(worst case)* | `+40` coins |

- **Later Boss Chests (Framework):** Boss 2 (*Lantern Abbot*, L7) adds a class-filtered **Rare Signature Helmet** (*Abbot's Brass Kabuto* / *Lantern-Woven Hood*); Boss 3 (*Many-Masked*, L9) adds a class-filtered **Rare Signature Gloves** (*Sanctum Iron Gauntlets* / *Unwritten Blade-Wraps*) alongside the guaranteed `Seam Weapon Skin`.
- **Reforge Preservation:** Any Rare Boss Armor piece can be **reforged to Tier 3 at Old Haru (`250` coins)** at Level 7, upgrading its base stats to full T3 (+1 small prestige edge) while keeping its signature look, its 2 Amber affixes, and its carried-forward Kintsugi mends.

### Economy & Kintsugi Fit Check (`progression/plan.md §4`)
- Because **4 armor slots (`Helmet`, `Chest`, `Gloves`, `Boots`)** have the exact same shop prices (`25 / 80 / 250` coins) and exact same 2 free Area 1 story slots (`D67`/`D88`) as `D5`, total Chapter 1 gear + bag spend remains **identical (`2,895` Guardian / `3,065` Duelist + `715` weapon mends = `3,610 / 3,780` out of `~4,600` baseline coins)**.
- Carrying Kintsugi Mend #1 (`6` coins at T1) + Mend #2 (`40` coins at T2) across all 4 armor slots costs only **`184` coins total** — leaving **`636–806` coins** (plus `120–180` coins per repeat Tide Cave clear) for potions, Checkpoint Scrolls, Haru's cosmetic shelf, and 3rd-mend T3 armor upgrades (`250` coins each).

---

## 4. Stats per Slot & Step-by-Step Numbers (Class Split)

### Baseline Reference (Current Hero Code & Campaign Level Curve)
From `scripts/core/combat_tuning.gd`, `scripts/actors/hero.gd:139–146, 1745`, `scripts/actors/combat_math.gd:11–14`, and `05-progression.md:11–22`:
- **Damage Formula:** `after_def = max(1.0, (raw * crit_mult if is_crit else raw) - target_def)` — **flat subtractive Defense!**
- **Current Hero Base Stats (naked / bare fists):**
  - `Defense`: **`1`** (`hero_base_defense`)
  - `Crit Rate`: **`3%`** (`0.03`) · `Crit Damage`: **`1.25×`**
  - `HP`: **`100`** in arena · Campaign: **`50`** (L1) → **`74`** (L4) → **`82`** (L5) → **`98`** (L7) → **`114`** (L9) → **`122`** (L10)
  - `MP`: **`30`** in arena · Campaign: **`30`** (L1) → **`39`** (L4) → **`42`** (L5) → **`48`** (L7) → **`54`** (L9) → **`57`** (L10)
  - `Guard Meter` *(Guardian only)*: `max_hp * guard_mult` (`1.0×` at T1)

> **Critical Flat-Defense Math Guardrail:**
> Today (`D90`), Guardian has `1 base + 4 shield = 5 DEF` and Duelist has `1 DEF` (open question `C7` in `13-open-questions.md:29`). Chapter 1 monsters hit for **`3–5`** (Area 1), **`6–9`** (Area 2), **`10–14`** (Area 3), and Bosses hit for **`8–12 / 11–16 / 13–19`** swipes (`22 / 30 / 34` red slams). If Guardian armor added `+4` or `+6` flat DEF on top of `5`, Area 2–3 monsters would collapse to `1` damage!
>
> **Solution (Proposal):** When armor slots ship, shift **`1` DEF** from `hero_shield_defense_bonus` (`4.0 → 3.0`) onto **Guardian's T1 Chest (`+1 DEF`)**. A geared T1 Guardian keeps the **exact `D90` total of `5 DEF`** (`1 + 3 + 1`), then steps cleanly to **`6 DEF` (T2)** and **`7 DEF` (T3)** — while Duelist steps cleanly from **`2 DEF` (T1) → `3 DEF` (T2) → `4 DEF` (T3)**! Guardian stays **`+3` DEF heavier** (plus Guard Meter & bigger HP), Duelist stops feeling paper-thin, and every Area 2–3 monster and boss stays genuinely dangerous.
>
> **MP Resource Note:** Per `03-classes-and-skills.md:85, 100`, **Guardian currently spends `0 MP` on every skill** (its resource is the **Guard Meter**, which scales off `max_hp`), whereas **Duelist spends `9 MP` per `Blade Spiral`**. Therefore Guardian armor invests its budget into **Max HP + Defense** (directly boosting both HP and Guard Meter), while Duelist armor invests into **Max MP + Crit Rate + Crit Damage**.

---

### A. Guardian (Heavy Armor — Pike + Kite Shield) — Step-by-Step Numbers

*Values below are **Blank base stats** before Rarity (`+1/+2/+3` affixes) and Kintsugi mends.*

| Slot | Stage 0 (Naked) | Tier 1: Driftwood (L1–4) | Tier 2: Cedar (L4–7) | Tier 2+ Rare Drop (Boss 1) | Tier 3: Shrine-Iron (L7–10) |
| --- | :-: | --- | --- | --- | --- |
| **Chest** *(Heavy Cuirass)* | — | `+4 HP, +1 DEF` | `+9 HP, +2 DEF` | **`+12 HP, +2 DEF, +1% Crit`** *(Sea-Gate Bulwark, Amber +2 affixes)* | `+15 HP, +2 DEF` |
| **Helmet** *(Iron Kabuto)* | — | `+3 HP` | `+6 HP` | *(Boss 2 rare helmet later)* | `+10 HP, +1 DEF` |
| **Gloves** *(Armored Gauntlets)* | — | `+2 HP, +1% Crit` | `+4 HP, +2% Crit` | — | `+7 HP, +4% Crit, +0.05× Crit Dmg` |
| **Boots** *(Iron Greaves)* | — | `+2 HP` | `+5 HP` | — | `+8 HP` |
| **Offhand** *(Kite Shield)* | — | `+1 HP, +3 DEF*, 1.00× Guard` | `+3 HP, +3 DEF*, 1.10× Guard` | — | `+5 HP, +3 DEF*, 1.20× Guard` |
| **Total Added by Gear** | `0` | **`+12 HP, +4 DEF, +1% Crit`** | **`+27 HP, +5 DEF, +2% Crit, 1.10× Guard`** | **`+30 HP, +5 DEF, +3% Crit`** *(w/ T2+ Chest)* | **`+45 HP, +6 DEF, +4% Crit, +0.05× Crit Dmg, 1.20× Guard`** |
| **Resulting Hero Totals** *(vs Base `1 DEF, 3% / 1.25×`)* | **DEF `1`** · Crit `3% / 1.25×` · HP `50` (L1) / `100` (Arena) · MP `30` | **DEF `5`** · **Crit `4% / 1.25×`** · HP `62` (L1) / **`86` (L4)** / `112` (Arena) · MP `30–39` · Guard `86` (L4) | **DEF `6`** · **Crit `5% / 1.25×`** · HP **`109` (L5)** / `125` (L7) / `127` (Arena) · MP `42–48` · Guard **`120` (L5)** | **DEF `6`** · **Crit `6% / 1.25×`** · HP **`112` (L5)** · Guard **`123` (L5)** | **DEF `7`** · **Crit `7% / 1.30×`** · HP **`143` (L7)** / **`167` (L10)** / `145` (Arena) · MP `48–57` · Guard **`200` (L10)** |

*\*If Lior prefers leaving `hero_shield_defense_bonus` at `4.0` untouched, Guardian Chest DEF shifts to `+0 / +1 / +1` (plus T3 Helmet `+1`) to hold the exact same `5 / 6 / 7` total DEF ceiling (see Open Point #2).*

---

### B. Duelist (Light Armor — Twin Blades + Offhand Charm) — Step-by-Step Numbers

*Values below are **Blank base stats** before Rarity (`+1/+2/+3` affixes) and Kintsugi mends.*

| Slot | Stage 0 (Naked) | Tier 1: Driftwood (L1–4) | Tier 2: Cedar (L4–7) | Tier 2+ Rare Drop (Boss 1) | Tier 3: Shrine-Iron (L7–10) |
| --- | :-: | --- | --- | --- | --- |
| **Chest** *(Light Vest / Haori)* | — | `+2 HP, +1 DEF` | `+6 HP, +2 DEF` | **`+8 HP, +2 DEF, +2% Crit`** *(Tidewalker Haori, Amber +2 affixes)* | `+10 HP, +2 DEF` |
| **Helmet** *(Headband / Hood)* | — | `+1 HP, +3 MP` | `+3 HP, +6 MP, +1% Crit` | *(Boss 2 rare hood later)* | `+5 HP, +10 MP, +2% Crit, +1 DEF` |
| **Gloves** *(Leather Wraps / Bracers)* | — | `+1 HP, +2% Crit` | `+2 HP, +4% Crit, +0.05× Crit Dmg` | — | `+4 HP, +6% Crit, +0.10× Crit Dmg` |
| **Boots** *(Shin-Wraps)* | — | `+2 HP` | `+4 HP, +1% Crit` | — | `+6 HP, +2% Crit` |
| **Offhand** *(Duelist Charm)* | — | `+1 HP, +2 MP, +0.05× Crit Dmg` | `+3 HP, +4 MP, +0.10× Crit Dmg` | — | `+5 HP, +6 MP, +0.15× Crit Dmg` |
| **Total Added by Gear** | `0` | **`+7 HP, +5 MP, +1 DEF, +2% Crit, +0.05× Crit Dmg`** | **`+18 HP, +10 MP, +2 DEF, +6% Crit, +0.15× Crit Dmg`** | **`+20 HP, +10 MP, +2 DEF, +8% Crit, +0.15× Crit Dmg`** | **`+30 HP, +16 MP, +3 DEF, +10% Crit, +0.25× Crit Dmg`** |
| **Resulting Hero Totals** *(vs Base `1 DEF, 3% / 1.25×`)* | **DEF `1`** · Crit `3% / 1.25×` · HP `50` (L1) / `100` (Arena) · MP `30` | **DEF `2`** · **Crit `5% / 1.30×`** · HP `57` (L1) / **`81` (L4)** / `107` (Arena) · MP `35` (L1) / **`44` (L4)** | **DEF `3`** · **Crit `9% / 1.40×`** · HP **`100` (L5)** / `116` (L7) / `118` (Arena) · MP **`52` (L5)** / `58` (L7) | **DEF `3`** · **Crit `11% / 1.40×`** · HP **`102` (L5)** · MP **`52` (L5)** | **DEF `4`** · **Crit `13% / 1.50×`** · HP **`128` (L7)** / **`152` (L10)** / `130` (Arena) · MP **`64` (L7)** / **`73` (L10)** |

---

### C. Class Split & Incoming Damage Sanity Check

| Benchmark Encounter | Raw Enemy Damage | Guardian Net Taken (Unblocked) | Duelist Net Taken | Feel Check |
| --- | :-: | :-: | :-: | --- |
| **Tide Cave L4 Cultist** *(T1 gear)* | `9–12` | **`4–7`** (`5–8%` of `86` HP) | **`7–10`** (`9–12%` of `81` HP) | Guardian shrugs off hits; Duelist feels real pressure if Dashes miss |
| **Boss 1 Easy — Bell Warden** *(L4, T1)* | `8–12` swipe · `22` slam | **`3–7`** swipe · **`17`** slam (`20%` HP / Guard) | **`6–10`** swipe · **`20`** slam (`25%` HP) | Matches `~25–30%` slam threat target; Shiori keeps both healthy |
| **Boss 1 Hard — Bell Warden** *(L5, T2)* | `11–16` swipe · `29.7` slam | **`5–10`** swipe · **`23.7`** slam (`22%` HP / `20%` Guard) | **`8–13`** swipe · **`26.7`** slam (`27%` HP) | Hard mode bites cleanly without unfair one-shots |
| **Area 2 Tier B Mob** *(L5–6, T2)* | `6–9` | **`1–3`** | **`3–6`** | Guardian feels heavy; mobs still scratch |
| **Boss 2 — Lantern Abbot** *(L7, T2)* | `11–16` swipe · `30` slam | **`5–10`** swipe · **`24`** slam (`19%` HP) | **`8–13`** swipe · **`27`** slam (`23%` HP) | Solo dungeon (no Shiori) — potions, guard, and evades matter |
| **Area 3 Tier C Mob** *(L8, T3)* | `10–14` | **`3–7`** | **`6–10`** | Never collapses to `1` damage even in full T3 |
| **Boss 3 — Many-Masked** *(L9, T3)* | `13–19` swipe · `34` slam | **`6–12`** swipe · **`27`** slam (`17%` of `159` HP) | **`9–15`** swipe · **`30`** slam (`21%` of `142` HP) | Heavy finale threat; Duelist's `13% / 1.50×` Crit + `73 MP` (`Crystal Flurry` fan `17 × 1.5 = 25.5`!) drives noticeably higher burst DPS to offset Guardian's `+3` DEF & `200` Guard Meter |

### Affix Pool & Kintsugi Alignment (`D6`, `D87`, `D102`)
- Keeps the canon 5-affix pool (`+2 max HP`, `+1 weapon hit high` [weapon only], `+3% crit rate`, `+2 HP per potion`, `+10% guard meter refill` [Guardian shield only]).
- **Small class-parity addition (Proposal):** Add **`+3 max MP`** (Duelist Helmet/Charm/Gloves only, in place of the Shield-only guard refill affix so Duelist rolls an equally useful 4-affix pool on offhand/armor).
- **Gilded 3rd-Mend Passives (`D102`, still open — sample direction):** Keep them tiny and readable (e.g., Gilded T3 Chest: `-10%` Burn duration; Gilded T3 Boots: `+0.15 m/s` out-of-combat travel speed only, `0` combat speed change).

---

## 5. Class Identity Summary: Guardian vs. Duelist

| Axis | Guardian (Pike + Kite Shield) | Duelist (Twin Blades + Charm) |
| --- | --- | --- |
| **Armor Weight & Fantasy** | **Heavy:** layered cuirass, iron/cedar pauldrons, half-kabuto, shin greaves | **Light:** agile surcoat/haori, cloth headband/circlet, single asymmetric shoulder guard, forearm wraps |
| **Class Accent Palette** *(matches Astra 37 icons)* | **Oxblood, hammered bronze, weathered iron, warm cedar** → Kintsugi gold at T3 | **Coastal blue, brushed steel, crisp ivory, slate indigo** → Kintsugi gold at T3 |
| **Stat Bias (T3 Total)** | **`+45 HP`**, **`DEF 7`**, **`1.20× Guard Meter (200)`**, `7% / 1.30×` Crit | **`+30 HP`**, **`DEF 4`**, **`+16 MP (73)`**, **`13% / 1.50×` Crit** |
| **Drop & Shop Filtering** | Boss chests & quest gear strictly grant **Guardian** armor/weapons; Old Haru shows Guardian gear tab once locked at Quest 2 | Boss chests & quest gear strictly grant **Duelist** armor/weapons & Offhand Charms; zero unusable off-class drops |

---

## 6. Cosmetics: Earning Sources & Show/Hide Helmet Toggle

### How Cosmetics Are Earned (Zero Real Money, Zero Stat Creep)

| Source | What It Grants | Examples (Chapter 1) | Rules / Guardrails |
| --- | --- | --- | --- |
| **1. Boss Drops & Wardrobe Unlocks** | Guaranteed boss first-clear fashion (`D60`) + automatic **Wardrobe skin unlock** whenever you loot a rare Boss Chest weapon or armor drop | • **Dusk Outfit** (Boss 2 first clear, `D60`)<br>• **Seam Weapon Skin** (Boss 3 first clear, `D60`)<br>• **Frostleaf / Tidecrest** weapon skins & **Sea-Gate Bulwark / Tidewalker Haori** chest looks (unlocked on Boss 1 rare drop) | Rare boss chests show exact % odds + pity. **Regular overland monsters never drop cosmetics (`D7`)** so trash loot stays clean. |
| **2. Old Haru's Shop (Coin Sink)** | Small **Keepsakes** tab unlocked **after clearing Boss 1** (so early coins always go to real gear/bags first) | • **Woven Rain Kasa (Straw Hat)** — `180` coins<br>• **Haru's Dockworker Mantle (Cape)** — `220` coins<br>• **Shrine-Keeper's Travel Coat (Outfit)** — `300` coins | Pure coin sink for players re-running Tide Cave Hard (`180` coins/clear) or doing all side quests. |
| **3. Quests & Achievements (Milestones)** | Canonical side-quest fashion (`D60`) + 3–4 non-grindy Chapter 1 skill/exploration achievements | • **Pine Cape** (Side 8: *Headland Warden*, `D60`)<br>• **Ferry Hat** (Side 16: *Ferryman's Hat*, `D60`)<br>• **Sea-Gate Crest Cloak** *(Achievement: Clear Tide Cave Hard)*<br>• **Silver-Leaf Circlet** *(Achievement: Defeat Bell Warden without dying / no-hit)*<br>• **Archivist's Ink Cape** *(Achievement: Complete Chapter 1 Leaf Archive — honors `D31` knowledge-only rule!)* | Achievements track automatically in save data and unlock directly into the Wardrobe with a brief HUD toast. |

### Show / Hide Helmet Toggle — **YES (Recommended)**
- **Why:** The Ward's **silver hair and amber eyes** (`09-art-and-design-system.md:38`) are the hero's #1 visual anchor at 118 px height. Many players will never equip a stronger metal helmet if it permanently hides their character's hair.
- **UI Placement:** A single eye-icon checkbox (**`Show Helmet`**) beside the **Helmet** slot on the Equipment screen (`I`), saved in `user://settings.cfg` (or profile save). **Default: ON** (so first-time players see their first helmet equip visually).
- **Exact Rule with Cosmetic Hats:**
  - **`Show Helmet = ON`:** Shows equipped Cosmetic Hat if present, else shows equipped Gear Helmet, else bare silver hair.
  - **`Show Helmet = OFF`:** Hides the **Gear Helmet** (stats still apply 100%). If the player intentionally equips a **Cosmetic Hat** (like `Ferry Hat`), the Cosmetic Hat **still displays** (with a small tooltip note); unequipping the Cosmetic Hat returns to bare silver hair.

---

## 7. Model & Swap Architecture in Godot 4.8 (`hero.glb` Rig)

### Real Rig & Engine Constraints Audited in This Repo
- **`assets/characters/hero/hero.glb`:** `12,000` tris, `10,369` verts, `1` mesh (`char1`), `1` material (`Material_0`), `1024²` texture, **`24` bones**:
  - Legs: `Hips` → `LeftUpLeg / LeftLeg / LeftFoot / LeftToeBase`, `RightUpLeg / RightLeg / RightFoot / RightToeBase`
  - **Inverted spine order (verified from glTF JSON!):** `Hips` → **`Spine02`** (lower) → **`Spine01`** (mid) → **`Spine`** (upper chest, parent of `LeftShoulder`, `neck`, `RightShoulder`!)
  - Arms: `LeftShoulder / LeftArm / LeftForeArm / LeftHand`, `RightShoulder / RightArm / RightForeArm / RightHand`
  - Head: `neck` → `Head` → `head_end` / `headfront`
- **Existing weapon/shield attachment (`scripts/actors/character_visual.gd:1223–1293`):** Spawns `BoneAttachment3D` children on `skeleton`, normalizes scale via `1.0 / parent_scale`, applies `Game.make_toon_material()` via `_apply_toon()`, and appends every `MeshInstance3D` to `_geoms` (so `set_flash()`, `set_screen_door()` OTS near-fade, and `set_dissolve()` automatically work on every attached prop!).
- **Hand curling (`character_visual.gd:911–1031`):** `_curl_hands()` procedurally generates **5 `ArrayMesh` variants** (`grip`, `fist`, `solo`, `stowed`, `twin`) of `char1` on load by curling vertices weighted `>= 0.5` to `RightHand` / `LeftHand`.

### Recommended 2-Layer Hybrid Swap Strategy (Zero Re-Rigging Needed for Chapter 1)

1. **Layer A — Base Body UV Texture Compositing (`Chest` cloth/surcoat, `Gloves` wraps, `Boots` leather/greaves, full-body `Outfit` cosmetics):**
   - Keep `hero.glb`'s single skinned mesh (`char1`) and its 5 `_curl_hands()` variants untouched.
   - Author each armor tier's **Chest cloth, Gloves, and Boots** (and `Dusk Outfit`) as **UV-aligned PNG patches** matching `hero_Material_0_baseColor.png`'s exact UV islands (face, hair, and crimson scarf stay untouched unless an Outfit overrides the scarf).
   - When the player changes gear or cosmetics on the Equipment screen (never per frame!), a small helper in `CharacterVisual` composites the active UV patches onto a cached `1024²` `Image` via `Image.blend_rect()` → updates one `ImageTexture` bound to `albedo_texture` on `char1`'s `ShaderMaterial`!
   - **Cost:** **`0` extra draw calls, `0` extra triangles, `0` extra bones, `0` clipping, 100% `_curl_hands()` compatibility.**

2. **Layer B — Rigid `BoneAttachment3D` Silhouette Parts (`Helmet/Hat`, `Shoulder Pauldrons`, `Short Cape`, optional T3 `Forearm Bracers` / `Shin Greaves`):**
   - Swapped at runtime via a generalized `CharacterVisual.set_armor_part(slot: StringName, cfg_section: StringName)` reusing the exact `BoneAttachment3D` + `_apply_toon()` + `_geoms` pipeline already built for weapons/shields!
   - **Bone mapping (verified against `hero.glb`):**
     - **Helmet / Hat** → **`Head`**
     - **Shoulder Pauldrons (part of Chest visual)** → **`LeftShoulder`** and **`RightShoulder`** *(clavicle bones, NOT upper arm — prevents shoulder plates rotating into the face during overhead attacks!)*
     - **Cosmetic Cape (short/mid mantle)** → **`Spine`** *(upper chest)*
     - **Optional T3 Forearm Bracers (Gloves accent)** → **`LeftForeArm`** and **`RightForeArm`** *(stays clear of wrist & `_curl_hands()`!)*
     - **Optional T3 Shin Greaves (Guardian Boots accent)** → **`LeftLeg`** and **`RightLeg`** *(stays clear of ankle bend!)*
   - **Runtime swap hygiene:** Removing/swapping a part must remove its `MeshInstance3D` references from `_geoms` before `queue_free()`, and re-apply current `screen_door` / `flash` values to newly attached meshes.

3. **Layer C — Skinned Torso Swap *(Deferred to Chapter 2+)*:**
   - Only if Chapter 2+ requires dramatically different full-body silhouettes (long coats, armored tassets), export skinned torso `.glb`s sharing `hero.glb`'s exact 24-bone `Skeleton3D`. Not needed for Chapter 1.

### What Meshy Can Make vs. What Needs Hand Work

| Task | Meshy (Requires Lior's Credit Approval) | Hand Work (Blender / Python UV / Godot) |
| --- | --- | --- |
| **Rigid 3D silhouettes** (Helmets, Ferry Hat, Pauldrons, Short Cape) | **Yes — base sculpt & starter albedo.** Generate standalone prop `.glb` from Nano Banana / painted reference images (clean silhouette, chunky chibi proportions). | **Mandatory cleanup in Blender:** decimate to `<= 800–1,200` tris, enforce watertight closed thickness (`>= 1.5–2 cm` rim so `outline.gdshader` never shatters), bake clean `512²` single-material albedo, smooth normals, fit directly over `hero.glb` rest & extreme poses, set exact bone pivot. |
| **Tier 1 → 2 → 3 body repaints & recolors** (Chest cloth, Gloves, Boots, `Dusk Outfit`, `Seam Weapon Skin`, `Tidecrest Pike`) | **No (`0` credits).** | **100% hand / script UV repaint** on existing `hero_Material_0_baseColor.png` / weapon UV maps (same zero-credit workflow as Astra 31 `paint.py`). |
| **Hair / scarf clearance & attachment offsets** | **No.** | **100% hand fitting** in Blender + `config/assets.cfg` offset tuning + 5-clip animation QA check in Godot. |
| **Future skinned armor (Ch. 2+ Layer C)** | Base sculpt only. | Weight transfer, bone-weight painting, seam stitching to `hero.glb`'s 24-bone rig in Blender. |

---

### First Set of Pieces to Make (Wave 1 Production List — 12 Pieces)

*Covers the entire Chapter 1 arc for both classes (`T1 → T2 → Rare Boss 1 Drop → T3` + all 4 canonical Ch. 1 Cosmetics). Zero Meshy credits spent until Lior approves the rigid-attachment batch.*

| # | Piece / Set Name | Tier | Class | Slot(s) | Build Method & Bone | Budget Cap | Look & Palette |
| :-: | --- | :-: | --- | --- | --- | --- | --- |
| 1 | **Driftwood Guard Set** | **T1** | Guardian | Helmet + Chest/Gloves/Boots | Layer A body patch + rigid leather/iron cap (`Head`) & small stitched shoulder pads (`Left/RightShoulder`) | Body `0` tris · Attachments `<= 1,100` tris total, `512²` | Plain weathered driftwood-brown leather, dull matte iron studs, hemp straps, muted slate cloth. Zero shine. |
| 2 | **Driftwood Skirmisher Set** | **T1** | Duelist | Helmet + Chest/Gloves/Boots | Layer A body patch + rigid knotted cloth headband (`Head`) | Body `0` tris · Attachment `<= 450` tris, `512²` | Plain dark-indigo wrap tunic, scuffed leather wrist/ankle wraps, weathered cloth headband. Crimson scarf prominent. |
| 3 | **Cedar Bastion Set** | **T2** | Guardian | Helmet + Chest/Gloves/Boots | Layer A body patch + rigid **Cedar Half-Kabuto** (`Head`) + **Cedar Plate Pauldrons** (`Left/RightShoulder`) | `<= 1,700` tris total (`900` helm + `800` pauldrons), `512²` | Warm lacquered cedar plates over oxblood surcoat, brushed bronze rivets & brow plate (matches Astra 37 Guardian frame). |
| 4 | **Cedar Gale Set** | **T2** | Duelist | Helmet + Chest/Gloves/Boots | Layer A body patch + rigid **Steel Brow Circlet** (`Head`) + **Asymmetric Left Shoulder Plate** (`LeftShoulder`) | `<= 1,050` tris total (`600` + `450`), `512²` | Coastal-blue & crisp ivory lamellar vest, brushed steel trim, sleek single left shoulder guard (matches Astra 37 Duelist frame). |
| 5 | **Sea-Gate Bulwark** *(Boss 1 Rare)* | **T2+** | Guardian | Chest | Layer A chest patch + rigid **Sea-Crest Twin Pauldrons** (`Left/RightShoulder`) | `<= 950` tris pair, `512²` | Deep tide-slate cuirass with wave-carved pale-silver rims & faint sea-foam inlay — pairs with `Tidecrest Pike`. |
| 6 | **Tidewalker Haori** *(Boss 1 Rare)* | **T2+** | Duelist | Chest | Layer A haori patch + rigid **Frostleaf Clasp Mantle** (`LeftShoulder`) | `<= 750` tris, `512²` | Glacier-blue & snow-ivory wrap haori with white-leaf silver clasp & pale-cyan cord — pairs with `Frostleaf Twin Blades`. |
| 7 | **Shrine-Iron Aegis Set** | **T3** | Guardian | Helmet + Chest/Gloves/Boots | Layer A body patch + rigid **Crested Shrine Kabuto** (`Head`) + **Gilded Shrine Pauldrons** (`Left/RightShoulder`) + optional Shin Greaves (`Left/RightLeg`) | `<= 2,700` tris total (`1,100` + `1,000` + `600`), `512²` | Dark forged shrine-iron laced with luminous **Kintsugi gold (`#FFD65A`)** seams & pale-gold crest (`#FFF5C2`). |
| 8 | **Shrine-Iron Tempest Set** | **T3** | Duelist | Helmet + Chest/Gloves/Boots | Layer A body patch + rigid **Kintsugi Forehead Crown** (`Head`) + **Gilded Shoulder Fins** (`Left/RightShoulder`) + optional Bracers (`Left/RightForeArm`) | `<= 1,950` tris total (`750` + `700` + `500`), `512²` | Deep shrine-indigo brigandine with glowing gold kintsugi lacquer lines, open forehead crown (keeps silver hair visible). |
| 9 | **Pine Cape** *(Side 8 — `D60`)* | Cosmetic | Both | Cape | Rigid short traveller's cloak (`Spine`) | `<= 900` tris, `512²` | Weathered pine-green cloth, brass clasp, slightly ragged hem ending above hips; shaped to clear stowed weapons. |
| 10 | **Ferry Hat** *(Side 16 — `D60`)* | Cosmetic | Both | Hat | Rigid conical woven bamboo `kasa` (`Head`) | `<= 900` tris, `512²` | Wide woven bamboo sedge hat with faded indigo chin cord; tilted slightly back so face & eyes read in ISO/OTS. |
| 11 | **Dusk Outfit** *(Boss 2 — `D60`)* | Cosmetic | Both | Outfit | Layer A full-body `1024²` texture repaint (`0` meshes) | **`0` extra tris, `0` draws** | Twilight plum-and-slate shrine-keeper robes with warm lantern-gold hem trim; keeps hero bright against cultists. |
| 12 | **Seam Weapon Skin** *(Boss 3 — `D60`)* | Cosmetic | Both | Weapon Skin | UV repaint on existing `sword`/`pike` (`progression/plan.md`) | **`0` extra tris, `0` draws** | Darkened shrine-iron blades with radiant luminous gold kintsugi veins. |

*(Fastest Lean Vertical Slice for first playtest: build **#1, #3, #7, #9, #10, #11** first — 3 Guardian tiers + 3 cosmetics — or **#1–#4 + #9–#10** to test both classes' T1 → T2 jump and cosmetic override toggle immediately!)*

---

## 8. Performance & Animation Clipping Risks (and Mitigations)

### Performance Risks (`docs/PERF_BUDGET.md`)

| Risk | Why It Matters Here | Concrete Mitigation |
| --- | --- | --- |
| **Draw-call budget on Low (`< 150` cap)** | 12 enemies already consume `109` draw calls on Low (`PERF_BUDGET.md:45, 61`), leaving only `~40` draws for real area scenery. Every extra single-material attachment adds `+1` draw on Low (`+2` on Medium with `outline.gdshader`). | Keep Chest cloth, Boots, and Gloves on **Layer A (single composited body texture = `0` extra draws)**. Cap simultaneous hero rigid attachments at **`<= 3` meshes** (`Head`, `Shoulders` [1 shared mesh/material or paired], `Cape` — max `4` with T3 bracers/greaves). Because there is **only 1 hero**, worst-case impact is **`+3` to `+4` draw calls on Low** (`< 3%` of budget). |
| **Hero triangle creep (`12k` base cap + `2×` Medium outline)** | `hero.glb` is already at `12,000` tris (`PERF_BUDGET.md:78`). Uncleaned Meshy helmets/pauldrons (`10k` tris each) would double hero cost and bloat Medium's inverted-hull pass. | Add an **`armor_prop` class** to `docs/PERF_BUDGET.md` and `tools/perf/model_report.gd`: **`<= 1,200` tris, `<= 1,500` verts, `1` material, `512²` texture, `0` bones** per piece, and **`<= 3,500` total equipped attachment tris** (`<= 15,500` hero total). Re-run `model_report.gd` and `stress_test.gd` (12 enemies + fully armored T3 hero) before merging. |
| **VRAM & Equip-Screen Stutter** | Loading lossless `1024²` textures (`4 MB` each) per piece adds VRAM fast; compositing textures during gameplay would stall frames. | All rigid armor pieces use **`512²`** (`1 MB` lossless / `< 0.25 MB` VRAM-compressed). Layer A `Image.blend_rect()` compositing runs **only when equipping/unequipping in the UI** (never per frame) and caches the resulting `ImageTexture` on the hero. |
| **Broken Shaders & OTS Fade** | `toon.gdshader` drives `flash`, `dissolve`, and OTS `screen_door` dithering per-instance via `CharacterVisual._geoms`. Unregistered armor parts stay floating solid when the OTS (`V`) camera pushes close or the hero dies! Thin single-sided hats/capes explode under `outline.gdshader`'s `0.016 m` normal extrusion. | Every attached armor/cosmetic node MUST go through `_apply_toon()` and register/unregister its `MeshInstance3D`s in `_geoms` on swap. Require **watertight closed shells (`>= 1.5–2 cm` rim thickness, smooth averaged normals)** on every rigid piece so `outline.gdshader` renders cleanly on Medium. |

### Animation Clipping Risks (`hero.glb` 24-Bone Rig & `10-animation.md`)

| Risk | Triggering Clips / Rig Details | Concrete Mitigation |
| --- | --- | --- |
| **Silver hair poking through Helmets** | `hero.glb`'s sculpted silver hair extends wide around `Head` (`~0.30 m` radius). Solid closed helmets will have hair spikes stabbing through the crown/temples. | Design all Chapter 1 helmets as **open-face / high-brow shapes** (headbands, circlets, half-kabuto sitting above the bangs, wide `kasa` hat) with **`+1.5–2.0 cm` hair clearance** fitted directly over `hero.glb` in Blender. Defer full-enclosed helms until a hair-hide mesh variant exists (Ch. 2+). |
| **Crimson scarf vs. Chest armor / Cape** | `hero.glb`'s iconic crimson scarf (`09-art-and-design-system.md:38`) wraps `Spine`/`neck` and hangs down the back. High chest collars or high capes will z-fight straight through it. | Keep every Chest armor neckline **below the crimson scarf** (preserving the hero's signature silhouette motif) and anchor Capes on `Spine` slightly below/behind the scarf knot. |
| **Pauldrons stabbing the face/cheek** | Chibi proportions (`1.20 m` tall, short arms, huge head) drive `LeftArm`/`RightArm` very close to the jaw during **`Leaping Slash`**, **`Shieldquake`**, **`Guardian's Roar` (F30)**, and **`twin_roll` (`D132`)**. | Keep pauldrons **compact (`<= 14–16 cm` Guardian, `<= 10–12 cm` Duelist)** and attach to **`LeftShoulder` / `RightShoulder`** (clavicle), NEVER `LeftArm` / `RightArm`, so plates tilt gently instead of rotating `150°` into the face. |
| **Cape clipping stowed weapons & legs** | Stowed weapons ride on `Spine` (`z = -0.12` to `-0.16 m` out of combat); long rigid capes without cape bones stab through thighs on **`run`**, **`twin_roll`**, and **`Step Back`**. | Keep Chapter 1 capes **short-to-mid length (ending above `Hips`/`Spine02`)** angled `12–18°` outward. When a cape is equipped, apply a small **`-0.03 m` Z offset** to `sheath_holder` / `back_pair` so stowed pike/blades rest cleanly outside the cloth. |
| **Gloves breaking `_curl_hands()`** | `CharacterVisual._curl_hands()` procedurally wraps `char1` hand vertices weighted `>= 0.5` to `RightHand`/`LeftHand` into 5 grip/fist meshes. A rigid 3D glove on `RightHand`/`LeftHand` will NOT curl and will clip every weapon grip. | **Never attach rigid glove meshes to `RightHand` or `LeftHand`.** Paint gloves onto **Layer A** (inherits `_curl_hands()` automatically) and attach optional T3 rigid bracers only to **`LeftForeArm` / `RightForeArm`** (`>= 2 cm` behind the wrist). |
| **Shield inner face vs. Left Bracer/Pauldron** | `shield_block` (`t = 0.12 s`) and `Shield Bash` (`D136`/`D140`) pull `LeftHand` tight across the chest with `kite_shield.glb`. | Keep left forearm bracers slim on the `-X` (outer) face and validate every piece against a **mandatory 5-clip QA checklist** (`twin_roll`, `leaping_slash`, `shieldquake`, `shield_block`, `roar`) in both **ISO** and **OTS (`V`)** cameras before merging. |

---

## 9. Open Points (for Lior)

1. **Chapter 1 Slot 6 (`Gloves` vs. `Ring`, updates `D5`/`D67`):**
   - *Question:* Swap `D5`'s invisible `Ring 1` slot for **Gloves** in Chapter 1 (`Weapon`, `Offhand`, `Helmet`, `Chest`, `Gloves`, `Boots` = 6 slots; Story 3 rewards Verdant Driftwood Gloves; Rings/Necklace wait for Ch. 2+), or keep `Ring 1` as a 6th invisible slot and add `Gloves` as a 7th?
   - **Recommended:** **Use `Gloves` as Slot 6 (6 total slots)** — keeps the exact `1,370`-coin armor economy, gives every Ch. 1 slot a clear stat role (Gloves = Crit) and physical identity, and keeps the chibi UI compact.

2. **Guardian Shield vs. Armor Defense Split (`D90`):**
   - *Question:* When armor ships, move `1` DEF from `hero_shield_defense_bonus` (`4.0 → 3.0`) onto Guardian's T1 Chest (`+1 DEF`) so a geared Guardian holds `5 → 6 → 7` DEF across T1–T3, OR keep `hero_shield_defense_bonus = 4.0` unchanged (giving T1 Guardian Chest `0 DEF` or raising Guardian's ceiling to `6 → 7 → 8` DEF)?
   - **Recommended:** **Move `1` DEF from Shield (`4 → 3`) onto T1 Guardian Chest (`+1`)** — keeps geared T1 Guardian at the exact `D90` value (`5 DEF`), makes buying T1 Chest immediately rewarding, and prevents Area 2–3 enemies from collapsing to `1` damage under flat Defense subtraction.

3. **Boss 1 Rare Armor Drops Alongside Weapons:**
   - *Question:* Add one class-filtered Amber T2+ Chest drop (**Sea-Gate Bulwark** / **Tidewalker Haori**) to the Bell Warden's boss chest alongside `Frostleaf`/`Tidecrest` (independent roll, **`10%` Easy / `25%` Hard**, shown odds & pity at clear `8` Easy / `4` Hard, reforgeable to T3 at Haru), or keep Boss 1 rare drops weapon-only?
   - **Recommended:** **Add the rare Chest drop** — makes repeat Tide Cave Easy/Hard clears twice as exciting and lets players pair their rare weapon (`Frostleaf` / `Tidecrest`) with a matching signature chest look.

4. **Cosmetic Earning Sources (updates `D7`/`D59`):**
   - *Question:* Approve all three zero-stat cosmetic sources — (a) Boss first-clears & rare-drop wardrobe unlocks, (b) 2–3 post-Boss-1 coin-sink items in Old Haru's shop (`180–300` coins), and (c) 3–4 Chapter 1 achievement cosmetics (Hard clear, Boss 1 No-Hit, Full Leaf Archive) — while keeping normal overland mob drops cosmetic-free?
   - **Recommended:** **Approve all three** — gives Hard-mode coins and the `D31` Leaf Archive meaningful prestige rewards without adding any stat creep or random mob trash.

5. **Show / Hide Helmet Toggle with Cosmetic Hats:**
   - *Question:* When **`Show Helmet` is OFF**, should an explicitly equipped Cosmetic Hat (e.g., `Ferry Hat`) still show (unequip the cosmetic hat to show bare silver hair), OR should `Show Helmet = OFF` hide both Gear Helmets and Cosmetic Hats?
   - **Recommended:** **Hide Gear Helmet only; let explicitly equipped Cosmetic Hats show** — players never accidentally hide a hat they just put on, while still freely showing the Ward's silver hair over stat helmets.

6. **3D Armor Budget & Wave 1 Production Scope (`docs/PERF_BUDGET.md`):**
   - *Question:* Approve the **Layer A (composited body texture) + Layer B (rigid `BoneAttachment3D` Helmets/Pauldrons/Short Cape)** pipeline, the new `armor_prop` cap (`<= 1,200` tris, `512²`, `1` mat, `0` bones; `<= 3` active attachments / `<= 3,500` total attachment tris), and which subset of the 12 Wave 1 pieces to build first (before any Meshy credit spend is requested)?
   - **Recommended:** **Approve Layer A + B and the `armor_prop` cap**, and start with **Pieces #1–#4 + #9–#10** (T1 & T2 sets for both classes + `Pine Cape` + `Ferry Hat`) as the first playable armor/cosmetic slice.

7. **Arena (`D81`) Testing Hook for Armor Tiers:**
   - *Question:* When armor stats are wired into `hero.gd`, add a compact `T0 (Naked) / T1 / T2 / T3` armor preset toggle inside the Arena `F3` stats panel (defaulting to current arena stats so all `933` existing autotests stay green)?
   - **Recommended:** **Yes** — lets combat & boss tuning test real T1/T2/T3 stats in the permanent test arena without breaking any existing test baselines.
