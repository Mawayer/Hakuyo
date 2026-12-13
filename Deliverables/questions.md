# Questions for Claude & User

Each question records Claude's proposal/ruling from `AntigravityInbox/01_feedback.md` and `AntigravityInbox/03_wave1_review.md` and its current status:
- **`Proposal`**: Claude's suggested default; used in drafts labelled `Proposal (Q<n>)`, pending review.
- **`Needs user decision`**: Touches an item marked **Open** in `docs/Hakuyo-game-design.md` (or overrules the design doc); drafts use Claude's proposal labelled `Proposal (Q<n>)` until the user rules.
- **`Closed — doc wording note`**: Resolved without changing numbers.

---

## A. Combat Feel & Revision 1–4 Drift

### Q1 — Revisions 1–4 drift vs. design doc
- **Question:** Revisions 1–4 (`HEAD 104a2b3`) changed move speed (`3.0` vs `4.2 m/s`), roll (`1.5 m / 0.32 s` + `0.08 s` recovery, full i-frames, uninterruptible, `0.45 s` cd vs `3.0 m / 0.36 s / 0.30 s` / `0.55 s`), block (physical shield-disc vs `150°` arc; committed `0%` move speed & `0.0` pushback at `104a2b3` vs `35%` design), camera zoom (enabled vs fixed), and unarmed punches (`Q` toggle at `104a2b3`). Which changes stay, and which revert to the design doc?
- **Claude's proposal:** Keep the `1.5 m` fully invulnerable uninterruptible roll, the shield-disc hit test (with the block gauge layered on top), and clip-measured hitboxes, and update the design doc to match. Demote camera zoom to a dev/review tool; gameplay uses the fixed `9.4 m` view. Leave move speed at `3.0` in the arena and settle `3.0` vs `4.2` in Phase 5 with real area scale. Block move speed (`0%` standing still vs `35%`) is now committed at `104a2b3` and ready for a user ruling.
- **Status:** `Decided (04_decisions D1)` *(user approved keeping 1.5 m full-i-frame uninterruptible roll, shield-disc hit test, standing-still block `0`/`0`, clip-measured hitboxes, dev-only zoom, and settling 3.0 vs 4.2 in Phase 5)*

### Q2 — Skills & MP re-entry (`Q/E/R` vs. unarmed toggle)
- **Question:** Since Q/E/R skills and MP were removed in Rev 1 and `Q` toggles sword/unarmed at `HEAD 104a2b3`, should unarmed move elsewhere so `Q`, `E`, `R` return to the 3 skill slots?
- **Claude's proposal:** Yes—`Q`, `E`, and `R` return to the three skill slots in Phase 3. Unarmed moves to Movement Lab (`F1`) only; it is not part of the game design.
- **Status:** `Proposal`

### Q3 — Sword combo damage & hitboxes
- **Question:** How should basic combo numbers split between data tables, `config/tuning.tres`, and `config/assets.cfg`?
- **Claude's ruling (`03_wave1_review.md` §3d) & Finisher (`04_decisions.md` D2):** Only the **damage multipliers** (`1× / 1.2× / 2.4×` weapon hit) go to `data/levels.json` (`hero_combat.combo_damage_mults`). **Knockback, stagger, hitstop, shake, and lunge stay in `config/tuning.tres`** as feel. Clip-measured hitboxes and timings stay in `config/assets.cfg`. For the finisher (`sw_cut3`), **`Decided (04_decisions D2)`**: re-bake hit 3 as a wide sweep near `170°` / `1.80 m` reach (`0.85 m` lunge) and re-run `--measure-hits` before Phase 3 packs.
- **Status:** `Proposal` for data/feel split (Claude §3d ruling applied); finisher wide-sweep re-bake is **`Decided (04_decisions D2)`**

### Q4 — Block gauge drain formula
- **Question:** How much block gauge (`max = 2× max HP`) does a blocked hit drain?
- **Claude's proposal:** Full raw hit damage (before `20%` chip). At `2× max HP`, a full gauge absorbs roughly two HP bars of raw damage.
- **Status:** `Proposal`

### Q5 — Missing skill parameters
- **Question:** What are the radii for Whirlwind spin and Ground slam, the animation length & shape for Shield Counter, and the geometry/timing for Crescent, Dash, and Burst?
- **Claude's proposal:** Whirlwind radius `2.0 m`; Ground slam radius `2.8 m`; Shield Counter `0.45 s`, `90°` cone, `1.6 m` reach; Crescent wave `1.2 m` wide at `14 m/s`, `6 m` range; Dash hit path `1.0 m` wide; Burst `0.35 s` wind-up, `9 m/s` knockback, `2.6 m` radius. *(Whirlwind/Ground slam radii and Shield Counter length/shape are Open in the design doc.)*
- **Status:** `Decided (04_decisions D9)` *(user approved all starting skill radii, shapes, and timings above)*

### Q6 — Damage roll & Chapter 1 stat formula
- **Question:** Should combat roll weapon hit from raw floats or rounded integers (noting L6 and L7 both round to `6–12`), and how do Attack Power, Defense, and gear bonuses apply in Chapter 1?
- **Claude's proposal:** Data holds unrounded formula values. Each hit rolls a uniform integer between rounded `low` and `high` (inclusive), applies combo/skill multiplier, then crit (`15%`, `1.6×`), rounds, min `1`. In Chapter 1, Attack Power = weapon hit, weapon gear adds flat to `low` and `high`, and there is no Defense (armour adds max HP only). L6 and L7 both showing `6–12` is acceptable.
- **Status:** `Proposal`

---

## B. Progression, Monsters, Bosses & Companion

### Q7 — Quest EXP table rounding
- **Question:** Linear progression for 15 story quests (`330→495`) sums to `6,190` (half-up to 5; doc says `6,195`) and 24 side quests (`155→230`) sums to `4,620` (doc says `4,640`). Keep formula sums or hand-adjust?
- **Claude's proposal & user decision (`04_decisions.md` D3 & D4):** Generate quest EXP from the linear formula (round half up to 5) with zero hand-adjusted quests. Under **`Decided (04_decisions D3 & D4)`**, story quests run `345→495` (sum **`6,300`**), side quests `155→230` (sum **`4,620`**), dungeon clears `975 / 1,000 / 1,250` (sum **`3,225`**), and Chapter 1 total is **`15,655`**.
- **Status:** `Proposal` for the linear round-half-up-to-5 formula rule; totals are **`Decided (04_decisions D3 / D4)`**

### Q8 — Caster, Summoner & Elite stats
- **Question:** What are the full stat blocks for Ranged caster, Summoner (+ minions), and Elite?
- **Claude's proposal:** Caster: HP `80%` of tier melee mid, bolt always violet (red stays boss-only in Ch. 1), `7 m` range, `8 m/s` bolt, `0.9 s` wind-up, `2.5 s` cooldown, tier EXP & coins. Summoner: tier HP, `8 s` cast, max `2` minions alive and `4` per life; minions give `0` EXP, `0` coins, no drops (`40%` tier HP). Elite (Open / should-have): deferred disabled placeholder (`2×` HP, `1.3×` dmg, `3×` EXP, guaranteed coin drop).
- **Status:** `Proposal` *(Elite deferred)*

### Q9 — Monster HP & damage ranges
- **Question:** Are Tier A/B/C HP (`25–35`, `50–70`, `100–140`) and swipe damage (`3–5`, `6–9`, `10–14`) per-variant fixed values or random rolls?
- **Claude's proposal:** Random uniform whole numbers: HP rolls once per spawn, damage rolls per hit, with role multipliers (Q8) applied on top.
- **Status:** `Proposal`

### Q10 — Pack attack tokens, crowd hitstop & respawn trigger
- **Question:** For packs of `3–6`, how many attack tokens exist, what is the crowd hitstop cap, and when does the `60 s` respawn timer start?
- **Claude's proposal:** `2` attack tokens per pack (`1` for a pack of 3), held from wind-up start until recovery ends. Crowd hitstop: one freeze per swing using the largest single value, capped at `0.09 s`. Respawn starts when the pack's last member dies.
- **Status:** `Proposal`

### Q11 — Boss attack timings & clear EXP payout
- **Question:** What are the boss telegraph/attack timings, red-slam radius/cooldown, and clear EXP payout timing?
- **Claude's proposal:** All clear EXP paid at once on boss death (shown as "boss + clear"). Starting timings: swipe wind-up `0.8 s`, recovery `0.9 s`; red slam wind-up `1.2 s`, ring radius `3.5 m`, cooldown `10 s`, impact timed against tuning so a roll started in the last `dash_duration + dash_recovery` is invulnerable through it. Per-boss differences come later.
- **Status:** `Proposal`

### Q12 — Status effect stacking & boss immunities
- **Question:** Do slow/stun/burn stack or refresh, and are bosses immune/resistant?
- **Claude's proposal:** Reapplying refreshes duration without stacking. Bosses are immune to stun (taking a `0.3 s` stagger instead) and take half-strength slow (`20%`).
- **Status:** `Proposal`

---

## C. Items, Economy, Quests & World Data

### Q13 — Shield stats & Chapter 1 gear slots
- **Question:** What stat bonus does a shield give, and which of the 10 gear slots ship in Chapter 1?
- **Claude's proposal:** Shield gives the same max HP bonus as armour (`+1 / +3 / +5` max HP), automatically growing the block gauge (`2× max HP`). Chapter 1 active slots: `weapon`, `shield`, `helmet`, `chest`, `boots`, and one `ring` (`ring_1`; the other 4 stay defined in schema but empty).
- **Status:** `Decided (04_decisions D5)` *(user approved 6 active Chapter 1 slots + shield max HP like armour)*

### Q14 — Rarity scaling & Kintsugi mending rules
- **Question:** Do rarities multiply base stats or add affixes, and what are Kintsugi mending costs and affixes?
- **Claude's proposal:** Rarity sets affix count only (no base-stat multiplier): `Blank 0`, `Verdant 1`, `Amber 2`, `Crimson 3`; any mended item becomes `Gilded` (tracking `mends` and `affix_ids` per instance). Mend cost: `25% / 50% / 100%` of buy price for mends `1 / 2 / 3`. Small affix pool: `+2` max HP, `+1` weapon hit high, `+3%` crit rate, `+2` HP per potion, `+10%` block gauge refill.
- **Status:** `Decided (04_decisions D6)` *(user approved affix counts by rarity, Gilded on mend, 25/50/100% mend costs, and 5-affix pool)*

### Q15 — Missing economy prices, sell ratio & quest coins
- **Question:** What are the coin prices for Checkpoint Scrolls, Kintsugi, rune respec, skill reset, sell-back ratio, and per-quest coin rewards?
- **Claude's proposal:** Omit rune respec and skill reset from Chapter 1 data (flag doc coin-sink list). Checkpoint Scroll = `15` coins. Gear sells for `25%` of buy price; junk has fixed per-item value. Per-quest coins: split `314 / 588 / 992` across each area's 13 quests (5 story, 8 side) with story paying `1.5×` side, rounded to whole coins summing exactly to the area total.
- **Status:** `Proposal`

### Q16 — Loot drop rates & fashion sources
- **Question:** What are the drop rates for gear, junk, chests, and bosses, and how does the player obtain fashion items in Chapter 1?
- **Claude's proposal:** Gear drops `3% / 4% / 5%` from Tier A / B / C (tier-matched shop gear; rarity `Blank 70% / Verdant 25% / Amber 5%`). Junk `15%` any kill. Dungeon chests always drop `1` gear item. Bosses always drop `1` Amber-or-better item + `1` large HP potion. Fashion comes only from quests and bosses in Ch. 1 (not random drops).
- **Status:** `Decided (04_decisions D7)` for fashion sources (quests & bosses only); monster/chest/boss drop rates remain `Proposal`

### Q17 — Inventory slots & currency naming
- **Question:** Confirm single coin unit vs. Gold/Silver, shared vs. categorized inventory slots, and how fashion items ship in Ch. 1.
- **Claude's proposal:** One coin unit. One shared inventory (`20` slots growing to `29`). Equipped items, quest items, and Leaves take `0` bag slots. Potions stack to `100` per slot.
- **Status:** `Decided (04_decisions D7)` *(one currency named `"coins"`, one shared 20→29 slot inventory, equipped/quest/Leaves take 0 slots, potions stack to 100)*

### Q18 — Shrines, scenes, names & Dungeon 1 reward
- **Question:** Missing names for Areas 2–3, Dungeons 1–3, Shrine Maiden spirit; how many shrines per area; should Dungeon 1 clear give a story reward?
- **Claude's proposal:** Use stable placeholder IDs now (`area_hub`, `area_1..3`, `dungeon_1..3`, `npc_old_haru`, `npc_shrine_maiden`, `shrine_hub`, `shrine_area_1..3`, `shrine_dungeon_1..3`) and add display names later. One shrine in the hub, each area, and inside each dungeon. Dungeon 1 clear reward: the first readable Leaf (story reward, not stats).
- **Status:** `Decided (04_decisions D8)` *(placeholder IDs `area_hub`, `area_1..3`, `dungeon_1..3`, shrines & Dungeon 1 clear reward `item_leaf_01` decided; display names and lore stay Open)*

### Q19 — Content time mismatch
- **Question:** Why did `11/8/22/15 min` appear to sum to `438 min` instead of `468 min`?
- **Claude's proposal:** Not a conflict—the `15 min` for hub/shops/walking is **per area**: `(5×11 + 8×8 + 22 + 15) × 3 = 156 × 3 = 468 min`. Only the design doc's wording needs clarification.
- **Status:** `Closed — doc wording note`

### Q20 — Quality auto-detection & accessibility defaults
- **Question:** How should Low/Medium GPU auto-detection work, and what are the defaults for text size and high-contrast telegraphs?
- **Claude's proposal:** On first launch read `RenderingServer.get_video_adapter_name()` and `get_video_adapter_vendor()`; pick `Medium` only for a known dedicated GPU, else `Low`; save once and never auto-override. Text size presets: `100% / 125% / 150%`. High-contrast telegraphs: brighter, higher-opacity fills plus distinct outline patterns (solid for violet, dashed for red) for colour-blind readability.
- **Status:** `Proposal`

### Q21 — Weapon tier bonus reading (`+1 to +2` / `+2 to +4` / `+3 to +6`)
- **Question:** The design doc lists shop weapon bonuses as `Weapon hit +1 to +2` (Tier 1), `+2 to +4` (Tier 2), and `+3 to +6` (Tier 3), without stating whether those are flat additions to `weapon_hit_low` and `weapon_hit_high` respectively or a random range.
- **Claude's proposal (`03_wave1_review.md` §3f):** Read as `+low / +high` flat bonuses (`+1 low / +2 high`, `+2 / +4`, `+3 / +6`), matching Q6's uniform integer roll between low and high.
- **Status:** `Proposal`

---

## Changelog

- **2026-12-13 (R3 fixes from `05_wave1_fixes_review.md`):** Updated Q3 finisher reference to `Decided (04_decisions D2)` and updated Q7 totals to `Decided (04_decisions D3 / D4)` (`6,300 / 4,620 / 3,225 / 15,655`, keeping the linear formula rule itself as `Proposal`).
- **2026-12-13 (`04_decisions.md` D1–D10 applied):** Updated Q1 (`D1`), Q5 (`D9`), Q13 (`D5`), Q14 (`D6`), Q16 fashion (`D7`), Q17 (`D7`), and Q18 IDs & D1 reward (`D8`) to `Decided (04_decisions D<n>)`.
- **2026-12-13 (Wave 1 review fixes):** Updated Q1 (removed "wait for QA", block speed committed at `HEAD 104a2b3`); amended Q3 per Claude's §3d ruling (damage multipliers only in data; feel stays in `tuning.tres`); changed Q16 status to `Needs user decision` (fashion sources Open); updated Q18 ID `hub` → `area_hub`; added Q21 (`Proposal`) for weapon tier bonus reading.
- **2026-12-13 (Task 1 revision):** Reformatted all 20 questions into Question / Claude's Proposal / Status; closed Q19 as doc wording note.
