# Chapter 1 Weapon Progression & Elemental Roadmap

- **Author:** Neon (Antigravity)
- **Date:** 2026-12-22
- **Status:** Design plan only — **no game code edited, no `git` run, no Godot launched.**
- **Parallel branch note:** `claude/playtest-dec22` (`AGENT_NOTES.md`, `20261222-165902-claude-playtest-dec22`) is switching the Duelist's starting sword back to a plain blade right now so the blue Frostleaf sword can become a drop. This plan locks that direction and connects it cleanly to Chapter 1's economy, awakening, Kintsugi, and VFX ramp.
- **Canon sources:** `docs/Hakuyo-game-design.md`, `docs/DECISIONS.md` (`D5`, `D59–D62`, `D66`, `D87`, `D102`, `D111`, `D115–D118`, `D123`, `D126`, `D130`, `D131`), `docs/PERF_BUDGET.md`, `Deliverables/design/world-map/plan.md`, `Deliverables/design/boss-1/design.md`, `Deliverables/design/lore-class-choice/{lore_update,conflicts}.md`, `Deliverables/design/ch1-quests/design.md`, `Deliverables/astra/12-kite-shield/NOTES.md`, `Deliverables/astra/31-duelist-frostleaf/README.md`.

---

## 1. Design Principles & Current Direction

1. **Small, grounded Chapter 1.** Chapter 1 (Levels `1–10`, `~8–9 h`) uses **three core tiers** matching the canon names (`Driftwood → Cedar → Shrine-Iron`, `D62`), plus **one signature rare chase drop per class** from Boss 1 (`Tide Cave`). No sprawling loot flood, no crafting professions, no gathering loops.
2. **Plain start → earned spectacle.** The Duelist starts with **plain steel twin blades** (NOT blue Frostleaf); the Guardian starts with a **weathered iron pike + plain/dormant shield**. Early-game slash trails and sparks are **plain steel-white and dust**; brighter martial colours arrive with awakening and rare drops; radiant gold Kintsugi marks Tier 3 peak.
3. **Frostleaf becomes a drop.** `frostleaf_dual.glb` (Astra 31) moves off the starting loadout and becomes a prized rare drop from **The Bell Warden** in Tide Cave, paired with a matching Guardian drop (**Tidecrest Pike**) for class fairness.
4. **Elements come much later.** Ice, fire, wind, and lightning belong to **Chapter 2+ (Levels 11–50)**. Chapter 1 weapons carry **zero elemental procs** — even Frostleaf's vivid cyan VFX in Chapter 1 are purely prestige visual flair until Chapter 2 awakens true elemental mechanics.
5. **Preserve existing decisions.** Reconciles cleanly with **story awakening at Boss 1 `45% HP` (`D117`)**, **hybrid shop / Tier 3 reforge (`D130`)**, **Duelist buyable offhand charm for 6-slot parity (`D130`)**, **Kintsugi carry-forward `1 → 2 → 3` (`D87`, `D130`)**, and **Tide Cave Easy/Hard repeatability (`D123`, `D126`, `D131`)**.

---

## 2. Chapter 1 Weapon Ladder (Levels 1–10)

### Overview Table

| Stage / Tier | Levels | How Acquired | Coin Cost | Duelist (2 Swords + Charm) | Guardian (Pike + Shield) | Weapon Hit (`D5`/`D62`) | Offhand Bonus (`D5`/`D90`) | Kintsugi Slots (`D87`/`D130`) | VFX Tier |
| --- | :-: | --- | ---: | --- | --- | :---: | :---: | :---: | :---: |
| **Stage 0: Unarmed** | `1` | Game start (Shipwreck Beach → Quest 1) | `0` | Bare fists *(no weapon mesh)* | Bare fists *(no weapon mesh)* | Fists `0.7× / 0.85× / 1.7×` | None | `0` | **Tier 0** (Dust) |
| **Tier 1: Starter** *(Driftwood)* | `1–4` | **Quest 2** — Pine Shore Shrine class choice (`D116`, `D129`) | `0` *(weapon)*<br>`40` *(Duelist charm)* | **Plain Twin Blades** (`sword.glb`, weathered steel) + *Driftwood Knot* charm | **Weathered Pike** (`pike.glb`) + **Weathered Kite Shield** (dormant) | `+1 to +2` | `+1 max HP` *(Guardian `+4 DEF`, `1.0×` guard)* | **`1`** (`15` coins) | **Tier 1** (Plain Steel) |
| **Tier 2: Awakened** *(Cedar)* | `4–7` | **Tide Cave Boss 1** mid-fight at **`45% HP`** (`D117`) — preceded by R2 & R6 ghost stirrings | `0` *(weapon)*<br>`130` *(Duelist charm)* | **Awakened Twin Blades** (polished steel + hairline gold seam) + *Cedar Seal* charm | **Awakened Guardian's Pike** + **Awakened Kite Shield** (emblem flash) | `+2 to +4` *(`+15%` flat POC mult)* | `+3 max HP` *(Guardian `+4 DEF`, `1.10×` guard)* | **`2`** *(carry #1 + `100` coins)* | **Tier 2** (Bright Martial) |
| **Tier 2+ Rare Drop** *(Signature)* | `4–7+` | **Tide Cave Boss 1** drop (`8%` Easy / `20%` Hard + pity; class-filtered) | `0` *(drop)* | **Frostleaf Twin Blades** (`frostleaf_dual.glb`, **Amber**, 2 affixes) | **Tidecrest Pike** (`pike_tidecrest.png`, **Amber**, 2 affixes) | **`+3 to +4`** *(tighter low floor)* | *(Uses equipped T2/T3 offhand)* | **`2`** *(upgradable to `3`)* | **Tier 2+** (Vivid Azure) |
| **Tier 3: Reforged** *(Shrine-Iron)* | `7–10` | **Old Haru** reforge (`D130`) once **Level 7** (Area 3: Torii Heights) | **`600`** *(weapon)*<br>**`400`** *(offhand)* | **Shrine-Iron Twin Blades** *(or Reforged Frostleaf)* + *Shrine-Iron Talisman* | **Shrine-Iron Pike** *(or Reforged Tidecrest)* + **Shrine-Iron Kite Shield** | **`+3 to +6`** | `+5 max HP` *(Guardian `+4 DEF`, `1.20×` guard)* | **`3`** *(carry #1–#2 + `600` coins → **Gilded Passive**)* | **Tier 3** (Radiant Gold Kintsugi) |

### Beat-by-Beat Details

#### Stage 0 — Bare Fists (Level 1, Intro & Quest 1)
- Hero wakes on Shipwreck Beach empty-handed (`lore_update.md:12`). No weapon or shield mesh anywhere on the model (`D91`).
- Simple dust/ivory punches (`Fx.fist_impact`) keep the first 20–30 minutes grounded so inheriting steel at Pine Shore Shrine feels earned.

#### Tier 1 — Plain Starter Class Arms (Levels 1–4, Quest 2)
- At **Pine Shore Shrine**, after the free trial bout (`D129`), the Ward permanently inherits the Fallen Warrior's **dormant, weathered steel** (`D116`):
  - **Duelist:** Plain steel twin blades (no blue crystal, no cyan glow). Old Haru stocks the **Driftwood Knot** offhand charm (`40` coins, `+1 max HP`) once the class is locked, giving 6-slot parity with the Guardian (`D130`).
  - **Guardian:** Weathered iron pike + dormant Kite Shield (`+1 max HP`, `+4 DEF`, `1.0×` Guard Meter). *(Open point #4 covers `buckler.glb` → `kite_shield.glb` timing.)*
- Half-legible name (`D99`) starts mostly blanked (`— — —`).
- **Kintsugi:** `1` mend slot unlocked at Haru's Landing Shrine (`15` coins = `25%` of the `60`-coin T1 weapon reference price).

#### Tier 2 — Story-Awakened Arms (Levels 4–7, Tide Cave)
- Follows `lore_update.md §4` & `boss-1/design.md §5`:
  - **R2 (Outer Floodgate):** Ghost Stirring #1 (subtle gold hairline wakes along the edge; small flavour text).
  - **R6 (Tide Cave Shrine):** Ghost Stirring #2 (half the weapon name legible; Shiori gives her `D24` violet-vs-red warning).
  - **R7 (Bell Warden at `45% HP`):** Full **Tier 2 Awakening** mid-fight — gold kintsugi chime, HUD banner (`WEAPON AWAKENED`), full name legible (`D99`), locks in permanently on victory (`+15%` flat POC multiplier in the arena build; Tier 2 `+2 to +4` hit in campaign scaling).
- **Kintsugi carry-forward (`D130`):** Mend #1 stays intact and **Mend Slot #2** unlocks (`100` coins = `50%` of the `200`-coin T2 reference price).
- Old Haru stocks **Cedar Seal** (Duelist T2 charm, `130` coins, `+3 max HP`).

#### Tier 2+ Rare Drop — *Frostleaf* (Duelist) & *Tidecrest Pike* (Guardian)
- **Where it drops:** **The Bell Warden** (Dungeon 1: Tide Cave) — exclusive to Boss 1 so Tide Cave's decided **Easy / Hard repeatability (`D123`, `D126`, `D131`)** has an exciting chase reward even after first clear.
- **Drop rates & bad-luck protection (Proposal):**

| Difficulty | Base Drop Rate | Hidden Pity per Miss | Guaranteed By Clear | Notes |
| --- | :---: | :---: | :---: | --- |
| **Tide Cave Easy** | **`8%`** | **`+4%`** | **10th clear** *(worst case)* | First story clear can lucky-drop it! |
| **Tide Cave Hard** | **`20%`** | **`+10%`** | **5th clear** *(worst case)* | Strong incentive to unlock & master Hard mode (`D123`) |

- **Class-filtered & clean duplicates:** Drops strictly match the hero's locked class — **Frostleaf Twin Blades** for Duelist, **Tidecrest Pike** for Guardian (never an unusable off-class drop). Any duplicate drop after the first converts into a crisp `+60` coin salvage bonus (never clogs the 20–29 slot inventory).
- **Rarity & stats:** Drops at **Amber rarity** (`2` pre-rolled affixes from the weapon affix pool, e.g. `+3% Crit Rate` and `+1 Weapon Hit High`, `D87`). Base hit **`+3 to +4`** — strictly better low-end consistency than Awakened T2 (`+2 to +4`), yet below Shrine-Iron T3 (`+3 to +6`) so Level 7 progression always matters.
- **Future-proof & cosmetic unlock:**
  - Looting Frostleaf/Tidecrest permanently unlocks its look in the cosmetic **Weapon Skin** fashion slot (`D59`), zero stats.
  - **Reforgeable to Tier 3:** At Level 7, Old Haru can reforge **Frostleaf/Tidecrest directly to Tier 3** (same `600` coins), keeping its signature look & azure VFX while upgrading its base stats to `+3 to +6` and opening Mend Slot #3. Players never have to throw away their prized drop!

#### Tier 3 — Shrine-Iron Reforge & Chapter 1 Peak (Levels 7–10, Area 3)
- Unlocked at **Level 7** via **Old Haru** at Haru's Landing (`D130` hybrid shop: **`600` coins weapon + `400` coins offhand = `1,000` coins total**).
- Reforges your current Tier 2 weapon (Awakened OR Frostleaf/Tidecrest) into **Tier 3 Shrine-Iron** (`+3 to +6` hit), preserving existing Kintsugi mends (`1–2`) and opening **Mend Slot #3** (`600` coins = `100%` of T3 buy price).
- Completing the **3rd Kintsugi mend** turns the weapon **Gilded** and grants its **small Gilded Passive** (`D102`, exact passive table deferred — see Open Point #3).
- **Blank Sanctum finale (`D60`, `D102`):** Boss 3 (*The Many-Masked*) briefly strips the Tier 3 weapon for a bare-fists phase; clearing Dungeon 3 rewards the cosmetic **`Seam Weapon Skin`** (`item_fashion_skin_seam`, luminous gold kintsugi seams, 0 stats).

---

## 3. Visual & VFX Step-Up Curve (Plain → Brighter → Radiant → Elemental Later)

Early combat stays intentionally grounded and steel-coloured so every weapon upgrade feels visibly louder and more rewarding — without ever clashing with **violet** (blockable enemy magic) or **crimson red** (heavy boss danger).

| VFX Tier | Used By | Weapon Model / Texture Look | `BladeTrail` Ribbon | `Fx` Hit Sparks & Skill Arcs (`special_arcs.gd`) |
| --- | --- | --- | --- | --- |
| **0: Unarmed** | Bare fists (L1) | No weapon mesh | None | Warm dust/ivory puff (`Fx.fist_impact`) |
| **1: Plain** | Starter Plain Twin Blades / Weathered Pike & dormant Shield | Matte weathered steel/iron, no inlay, no glow | Desaturated steel-white `#D8DCE2` / `#9AA2AE`, lower alpha `0.45` | Pale grey-white steel sparks; dusty stone ring on Shieldquake / Leaping Slash; **plain steel needles `#E2E7EE`** on Crystal Flurry *(no bright cyan yet!)* |
| **2: Awakened** | Story-Awakened T2 weapons (Boss 1 `45% HP`) | Polished bevel + thin hairline gold seam on existing UV | Brighter martial tones, full alpha `0.62`: Guardian `#FFF8DE` / `#FFD37F` · Duelist `#F0F8FF` / `#A8D8EE` | Sharper white-gold / pale-sky contact glints; Guardian **Kite Shield star emblem flash** (`Astra 12` UV tiles 13–15, `#EAF6FF` on Roar & Shieldquake) |
| **2+: Azure Drop** | **Frostleaf** (Duelist) & **Tidecrest Pike** (Guardian) | `frostleaf_dual.glb` (blue-turquoise inlay, white leaf, gold crystal) / `pike_tidecrest.png` | Vivid glacier-cyan & silver (`Hero.ICE` `#74E9FF`, `Hero.SILVER` `#DCFCFF`), alpha `0.66` | Faceted cyan crystal fan on Crystal Flurry, bright sea-steel arcs *(already built in `special_arcs.gd`!)* — **visual prestige only in Ch. 1** |
| **3: Gilded Peak** | Tier 3 Shrine-Iron & 3rd-Mend Gilded / `Seam Weapon Skin` | Darkened shrine-iron + luminous gold kintsugi veins | Brightest non-elemental trail, alpha `0.72`: `KINTSUGI_GOLD` `#FFD65A` & `KINTSUGI_CORE` `#FFF5C2` *(already in `hero.gd:149`)* | Crisp R charge gleam (`_gleam()`), richer `1.26×` gold spark burst on finishers/crits (`hero.gd:2764`) |
| **4+: Elemental** *(Ch. 2+)* | Imbued / Ch. 2+ dungeon weapons | Element-tinted inlay / seam | Element-tinted ribbon (see §5 palette) | Element spark motif + matching status proc |

### Minimal Code Hook (for Future Code Session)
Today `hero.gd` and `special_arcs.gd` use a binary `weapon_awakened: bool` toggle. Replace that single switch with a small enum driven by the equipped item's data field:
```gdscript
enum WeaponVfxTier { PLAIN, AWAKENED, AZURE, GILDED, ELEMENTAL }
```
- Zero shader rewrites, zero extra draw calls — every tier simply picks a palette entry + trail alpha scalar.

---

## 4. Economy, Kintsugi & EXP Alignment Check

Reconciled directly against `docs/Hakuyo-game-design.md:390–422` and `Deliverables/design/ch1-quests/design.md`:

| Category | Coins (Ch. 1 Baseline) | Notes & Decision Fit |
| --- | ---: | --- |
| **Expected Income (Story + Side + Kills + First Dungeon Clears)** | **`~4,600`** | Area 1 `~650–716` · Area 2 `~1,360` · Area 3 `~2,610` |
| **Optional Repeat Tide Cave Clears** | `+120` Easy / `+180` Hard per run | `+100` one-time first Hard clear bonus (`D123`, `D126`). Funds Kintsugi while farming Frostleaf/Tidecrest! |
| **Armour + Ring (4 slots, T1–T3, minus 2 free A1 quest slots)** | `-1,370` | Unchanged from canon economy |
| **Bag Upgrades (3 bags: `75 + 150 + 300`)** | `-525` | Unchanged |
| **T1 / T2 Story Weapons** | `0` | Earned via Quest 2 (`D116`) and Boss 1 Awakening (`D117`) |
| **Duelist T1 + T2 Offhand Charms (`40 + 130`)** | `-170` | 6-slot parity with Guardian's Kite Shield (`D130`) |
| **T3 Reforge (Weapon `600` + Offhand `400`)** | `-1,000` | Matches `D130` (`600–1,000` coin range) |
| **Weapon Kintsugi — Carried Forward (`T1 → T2 → T3`)** | **`-715`** | Mend #1 at T1 (`15`) + Mend #2 at T2 (`100`) + Mend #3 at T3 (`600`) — rewards mending early without letting T1 skip T3's `600`-coin final mend (`D87`, `D130`) |
| *(Comparison: Mending a fresh T3 item from scratch)* | *(`-1,050`)* | *`150 + 300 + 600` — same as `Hakuyo-game-design.md:400`* |
| **Remaining Margin (Armour/Offhand Kintsugi, Potions, Scrolls)** | **`~820` (Duelist) / `~990` (Guardian)** | Absorbs `4 / 10 / 20` HP potions, `15`-coin Checkpoint Scrolls, and armour mends cleanly |

### Level & Pacing Alignment
- **L1 (`0–30 min`):** Shipwreck Beach → Quest 1 on bare fists (Stage 0).
- **L1 → L2 (`30–60 min`):** Quest 2 Pine Shore Shrine → inherit Plain Starter Arms (T1); optional Mend #1 (`15` coins).
- **L4 → L5 (`~2.5 h`):** Tide Cave Boss 1 (*Bell Warden*) → mid-fight Awakening (T2); `8%` chance to drop Frostleaf/Tidecrest on first kill; optional Mend #2 (`100` coins).
- **L5+ (Optional):** Tide Cave Hard repeats (`20%` drop + pity, `180` coins, `99` kill EXP) for players chasing Frostleaf/Tidecrest or extra coins.
- **L7 (`~4.5 h`):** Area 3 (*Torii Heights*) → Old Haru T3 Shrine-Iron Reforge (`600 + 400` coins) + Mend #3 (`600` coins, Gilded Passive).
- **L9–10 (`~7.8–9 h`):** Dungeon 3 (*Blank Sanctum*) → weapon-theft bare-fists phase + `Seam Weapon Skin` cosmetic clear reward.

---

## 5. Roadmap for Elements Later (Chapter 2+ / Levels 11–50)

Elements stay **completely out of Chapter 1** so early combat stays clean and readable while the game's core mechanics settle. To make Chapter 2 integration effortless, Chapter 1 item JSON definitions simply include two reserved fields: `"element": "none"` and `"vfx_tier": "plain" | "awakened" | "azure" | "gilded"`.

| Order | Element | Palette (Safe vs. Violet/Red Enemy Tells) | Gameplay Identity (Reuses Existing Systems) | Natural Chapter 2+ Tie-In |
| :-: | --- | --- | --- | --- |
| **1st** | **Ice** | Glacier Cyan `#65E5FF` + Frost White `#E4F7FF` | Chill → **Slow (`40%`, reuses existing status effect)**; bonus shatter hit on combo finisher vs slowed target | **Upgrades Frostleaf / Tidecrest lineage** from visual-only Ch. 1 prestige into true Ice weapons! |
| **2nd** | **Fire** | Warm Ember Orange `#FF8A2B` *(distinct from crimson danger `#FF3B1F`)* | **Burn (`% max HP/s`, reuses existing `status_burn`)** on combo finisher / heavy skill | Tied to shrine braziers / volcanic caverns in Ch. 2 |
| **3rd** | **Wind** | Pale Seafoam-White `#A6F5D4` | Tempo & flow: brief `+10%` attack/move speed ripple or subtle inward pull on `E` / finisher | Pairs naturally with Duelist mobility & coastal themes |
| **4th** | **Lightning** | Pale Yellow-White `#FFF275` | Burst & pack clear: short chain-arc spark hitting `1–2` nearby enemies on crit or skill finisher | Late-game high-skill crit payoff |

- **How players get elements (no crafting bloat):** Through **Elemental Kintsugi** (imbuing an element into a weapon seam at dedicated Chapter 2+ shrines for coins) and **boss/dungeon weapon drops**.
- **Perf guardrail:** Elements recolour existing `BladeTrail`, `special_arcs.gd`, and pooled `Fx` bursts — **`0` new draw calls per enemy** on Low quality.

---

## 6. Asset Breakdown (Reuse vs. New)

Strictly obeys `docs/PERF_BUDGET.md` prop caps (`<= 2,500` tris, `1` material, `512²` texture, `0` bones). **Zero new 3D weapon meshes and zero Meshy credits are required for all of Chapter 1.**

### Reusable Today (`0` Credits)

| Asset / System | Current Spec | Role in Chapter 1 Progression |
| --- | --- | --- |
| `assets/props/sword/sword.glb` + `sword_Image_0.png` | `1,985` tris, `512²`, 1 mat | **Duelist Tier 1 Plain Twin Blades** *(note: for Astra 34 closed-hand short-grip fit, reuse `frostleaf_dual.glb` mesh geometry with `sword_Image_0.png` plain steel albedo)* |
| `assets/props/sword/frostleaf_dual.glb` + `frostleaf_dual_Image_0.png` | `1,985` tris, `512²`, 1 mat (Astra 31) | **Duelist Rare Drop: Frostleaf Twin Blades** (Tide Cave Boss 1) |
| `assets/props/pike/pike.glb` + `pike_pike.png` | `< 2,500` tris, 1 mat | **Guardian Tier 1 Weathered Starter Pike** |
| `assets/props/buckler/buckler.glb` | `2,024` tris, `512²`, 1 mat | Current Guardian starter shield (or fallback until Astra 12 integrates) |
| `Deliverables/astra/12-kite-shield/kite_shield.glb` | `2,356` tris, `512²`, UV tiles 13–15 glow-ready | **Guardian Kite Shield** (T1 dormant / T2 emblem flash on Roar & Shieldquake) |
| `blade_trail.gd`, `special_arcs.gd`, `fx.gd`, `toon.gdshader` | Pooled, 0 alloc/frame | All 4 non-elemental VFX tiers via palette + alpha table |
| `weapon_awaken` SFX (audio pass 01, `D139`) | In game | Boss 1 mid-fight `45% HP` awakening chime |

### New Lightweight Assets Needed for Chapter 1

| Category | Count | Items | Workflow / Spec |
| --- | :-: | --- | --- |
| **Texture repaints** *(same UV, 0 geometry edits)* | **6** | `sword_awakened.png`, `pike_awakened.png`, `pike_tidecrest.png` *(silver-blue sea-steel + white leaf inlay on `pike.glb`)*, `sword_t3_shrine_iron.png`, `pike_t3_shrine_iron.png`, `kite_shield_t3_shrine_iron.png` *(dark iron + gold kintsugi seams; shared/brightened for Boss 3 `Seam Weapon Skin`)* | `512²` PNG via Astra's zero-credit UV repaint workflow (same as Astra 31 `paint.py`) |
| **2D inventory / loot icons** | **15** | 4 Duelist weapons (`Plain`, `Awakened`, `Frostleaf`, `Shrine-Iron`) · 3 Duelist charms (`Driftwood Knot`, `Cedar Seal`, `Shrine-Iron Talisman`) · 4 Guardian pikes (`Weathered`, `Awakened`, `Tidecrest`, `Shrine-Iron`) · 3 Guardian shields (`Dormant`, `Awakened`, `Shrine-Iron`) · 1 `Seam Weapon Skin` *(plus 1 Gilded corner-frame overlay)* | `64×64` or `128×128` PNG under `res://assets/ui/items/` (0 3D draw calls) |
| **SFX (later polish)** | **2** | `loot_rare.wav` (Frostleaf / Tidecrest drop chime), `reforge_mend.wav` (Haru reforge / Kintsugi shrine chime) | Synthesized or audio pass 02 |
| **Deferred to Chapter 2+** | — | 4 elemental badge icons (`Ice`, `Fire`, `Wind`, `Lightning`), Ch. 2 dungeon weapon meshes/repaints, elemental VFX motifs | Not needed for Chapter 1 |

---

## 7. Open Points (for Lior)

1. **Guardian rare drop (*Tidecrest Pike*):** Confirm adding **Tidecrest Pike** as Guardian's Tide Cave Boss 1 rare drop paired with **Frostleaf** (recommended for class fairness), or keeping Frostleaf as a Duelist-only drop in Chapter 1.
2. **Drop rate & source scope:** Confirm **`8%` Easy / `20%` Hard** (with pity guarantees at clear `10` Easy / `5` Hard) exclusively on **The Bell Warden**, versus adding a tiny `~2%` chance on Tide Cave / Area 2 Elites.
3. **3rd-mend Gilded Passive effects (`D102`):** Exact passive bonuses for Tier 3 weapons, shields, and Duelist charms remain open in `docs/Hakuyo-game-design.md:518`.
4. **Guardian shield model progression:** Choose between (a) starting Quest 2 directly with `kite_shield.glb` (dormant → white-silver emblem flash at Boss 1 Awakening, matching `Astra 12`) or (b) starting with `buckler.glb` and swapping mesh to `kite_shield.glb` at Boss 1 Awakening.
5. **Kintsugi carry-forward cost & Duelist charm delta:** Confirm that early-mended weapons pay `15 + 100 + 600 = 715` coins total across `T1 → T2 → T3` (vs `1,050` coins on a fresh T3 item) and that Duelist paying `40 + 130 = 170` coins for T1–T2 offhand charms feels fair alongside Guardian's story-inherited shield.
