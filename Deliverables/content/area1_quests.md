# Area 1 Content Outline: Hub, Shore & Forest Edge, Dungeon 1 (Task 9 — Plan Row 23)

Lore-faithful outline of Area 1's **5 story steps** and **8 side requests**, leading from Old Haru's landing-permit fine in the Hub shrine through Area 1 (Shore and Forest Edge) into Dungeon 1 (First Cave).

- **EXP column:** Uses **`Decided (04_decisions D3)`** (`story 345->495` linear = `[345, 355, 365, 375, 390]` = `1,830` in Area 1; `Dungeon 1 clear = 975`; Area 1 post-dungeon `4,320`, Level 5 `+160` margin surviving 1 L4 death). Pre-D3 baseline (`330..375` / `900`) is noted in parentheses for traceability.
- **Coins column (`Proposal (Q15)`):** Exact Area 1 quest coin split from `Deliverables/balance_report.md` (`5` story = `[31, 31, 31, 31, 30]` = `154`, `8` side = `8 × 20` = `160`; **total `314` coins**; does not change under Option D). All values use the single currency **`coins`** (`Decided (04_decisions D7)`).
- **Open lore untouched:** The aunt's death (Chapter 1 reveals nothing about it), what hit the Earth / who built the shrines / where the evil's magic comes from, the Shrine Maiden Spirit's name, and Boss 1's name all remain **Open**. Boss 1's visual silhouette is **`Decided (Lior, Dec 13, 07_wave2_review Q3: Tall Bell-Cloak Warden)`**. Story hooks and sample dialogue marked `Proposal` are proposals only.
- **First readable Leaf (`Decided (04_decisions D8)`):** **`item_leaf_01` (Dungeon 1 clear reward)** is the first and only readable Leaf in Area 1; all earlier carvings/notches are unreadable or non-Leaf tally marks so side quests can be completed in any order before the clear.
- **Valid `world.json` givers:** All 13 Area 1 quests use `giver_npc_id = npc_old_haru` (with `npc_shrine_maiden` joining inside `dungeon_1` on `quest_story_05`), so every quest validates against `world.json` `npcs[]` without requiring a schema change for world-object givers.

---

## Pacing & Totals Summary

| Component | Count | Minutes | Decided EXP (`04_decisions D3`) | Pre-D3 Doc EXP | Quest / Clear Coins (`Proposal (Q15)` quest split) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Story steps (`quest_story_01..05`) | 5 | 55 (`5×11`) | **`1,830`** | `1,765` | `154` |
| Side requests (`quest_side_a1_01..08`) | 8 | 64 (`8×8`) | **`1,335`** | `1,335` | `160` |
| Dungeon 1 (First Cave + Boss 1) | 1 | 22 | **`975`** | `900` | `120` (boss) |
| Hub, shops & walking share | — | 15 | — | — | — |
| Area 1 monster kills (~180 Tier A) | — | *(in quests)* | **`180`** | `180` | `216` (60% drop) |
| **Area 1 Total** | **13 quests + D1** | **156 min** | **4,320** *(L5, +160)* | *4,180 (L5, +20)* | **650** |

---

## Part A — 5 Story Steps (`area_hub` → `area_1` → `dungeon_1`)

### 1. `quest_story_01` — Unpermitted Arrival
- **Giver:** `npc_old_haru` (`area_hub`) | **Type:** `kill` + `explore` (combat tutorial) | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`345`** *(pre-D3: `330`)* | **Coins (`Proposal (Q15)`):** `31` | **Rewards:** `2 × item_potion_small`
- **Objective & Marker:** Clear the small cultist patrol blocking the broken landing pier (`3` Tier A melee cultists) and recover Haru's stamped toll lantern (`marker_a1_pier_gate`). Teaches the 3-hit sword combo and buckler block against violet swipes.
- **Sample Dialogue (`Proposal`):**
  - **Old Haru:** *"No ferry ticket, no landing stamp, and you dripped seawater on my dry ledger. That's a forty-coin fine."*
  - **Old Haru:** *"Empty pockets? Naturally. Go chase those skull-headed trespassers off the north pier and bring back my lantern. I'll call it a payment plan."*
  - **Knight (on returning):** *"They bowed to an empty stone before they swung at me."*
  - **Old Haru:** *"Yes, very polite right up until the swinging. Keep your buckler up for the violet ones."*

### 2. `quest_story_02` — The Dark Torii
- **Giver:** `npc_old_haru` | **Type:** `explore` + `puzzle` | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`355`** *(pre-D3: `340`)* | **Coins (`Proposal (Q15)`):** `31` | **Rewards:** `1 × item_potion_small` *(unreadable stone carving observed in-world only — not a Leaf item, zero text decoded before `item_leaf_01`)*
- **Objective & Marker:** Follow a cultist ritual circuit along the driftwood shore (`Proposal`: their dusk circuits trace old shrine routes) to locate the darkened Shore Shrine (`shrine_area_1`, `marker_a1_shore_shrine`), light its two toppled stone lanterns in order, and clear the pack guarding it (introduces dodge roll & pack spacing).
- **Sample Dialogue (`Proposal`):**
  - **Old Haru:** *"If you're going to stand around looking solemn, go check the old torii past the driftwood. The cultists have been walking laps around it since Tuesday."*
  - **Old Haru:** *"There's an old slate tucked under the floorboards. Don't bother trying to read it—nobody can make out those strokes anymore."*
  - **Knight (inspecting the slate):** *"(Completely unreadable—yet two of the curved strokes look like the weave along my aunt's scarf.)"* *(Proposal from design doc)*

### 3. `quest_story_03` — Restoring the Shore Shrine
- **Giver:** `npc_old_haru` | **Type:** `deliver` + `kill` | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`365`** *(pre-D3: `355`)* | **Coins (`Proposal (Q15)`):** `31` | **Rewards:** Unlocks `shrine_area_1` (restored at zero coin cost; warm lantern light pushes mist back), `1 × item_scroll_checkpoint`
- **Objective & Marker:** Recover the cracked offering bell carried by a Cultist Caster (`mon_cultist_caster_a`) at the forest edge (`marker_a1_bell_grove`), place it on the Shore Shrine altar (`shrine_area_1`), and restore the shrine. Teaches blocking violet caster bolts.
- **Sample Dialogue (`Proposal`):**
  - **Old Haru:** *"One of the tall-hooded ones walked off with the shrine bell. No respect for municipal property."*
  - **Old Haru:** *"Set it back on the altar when you're done. No fee, no catch—the island just breathes a little easier when a shrine wakes up."*
  - **Knight (as the shrine glows warm):** *"The mist pulled back from the road. The carved slate under the torii caught the light too—still unreadable, but it felt warm."*

### 4. `quest_story_04` — The Ledger's Margin
- **Giver:** `npc_old_haru` | **Type:** `explore` + `kill` | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`375`** *(pre-D3: `365`)* | **Coins (`Proposal (Q15)`):** `31` | **Rewards:** `1 × item_t1_ring` *(Verdant rarity, Proposal)* *(no Leaf item before `item_leaf_01`)*
- **Objective & Marker:** Follow the newly lit path into the pine ridge toward the cave mouth (`marker_a1_cave_approach`), defeat the Cultist Summoner (`mon_cultist_summoner_a`) performing a dusk rite in front of the sealed torii, and inspect the weathered stone lintel opening Dungeon 1 (`dungeon_1`).
- **Sample Dialogue (`Proposal`):**
  - **Old Haru:** *"Funny thing. I flipped back in my ferry ledger to log your fine, and your landing was already written in the margin."* *(Proposal from design doc)*
  - **Old Haru:** *"Dated years before you were born. Tidy handwriting—not mine. Anyway, the cave gate's open now, if you'd rather not think about that."*
  - **Knight:** *"Who wrote it?"*
  - **Old Haru:** *"Ledger doesn't say. Just lists a fare of zero and 'one cave, overdue.'"*

### 5. `quest_story_05` — First Cave, First Leaf (`dungeon_1`)
- **Giver:** `npc_old_haru` (continues inside `dungeon_1` with `npc_shrine_maiden`) | **Type:** `clear_dungeon` | **Minutes:** `11` *(+ `22` min dungeon run)*
- **EXP (`Decided (04_decisions D3)`):** **`390`** *(pre-D3: `375`)* + Dungeon 1 clear **`975`** *(pre-D3: `900`)* | **Coins:** `30` (`Proposal (Q15)`) *(+ `120` Boss 1, doc)* | **Rewards:** **`item_leaf_01` (First Readable Leaf, `Decided (04_decisions D8)`)** + Boss 1 guaranteed Amber+ gear & large potion
- **Objective & Marker:** Enter Dungeon 1 (`dungeon_1`, `marker_d1_boss_hall`): **upon entering the dungeon, the Shrine Maiden Spirit (`comp_shrine_maiden`, name Open) appears** and binds to follow and heal the Knight (`docs/Hakuyo-game-design.md`). Continue inside to awaken `shrine_dungeon_1`, fight through Tier A packs, and defeat **Dungeon 1 Boss** (`boss_dungeon_1`, Tall Bell-Cloak Warden `Decided (Lior, Dec 13, 07_wave2_review Q3)`, name Open — violet blockable swipe + red dodge-only slam).
- **Sample Dialogue (`Proposal`):**
  - **Shrine Maiden Spirit (at the dungeon entrance):** *"You still breathe. Stand near the lantern if you intend to keep doing so—I cannot die twice, so I will handle the mending."*
  - **Shrine Maiden Spirit (before boss hall):** *"Violet is their borrowed trick; your iron will hold it. Red is older. Do not meet red with a shield."* *(Proposal — sample combat-hint line; where the evil's magic comes from remains Open in the design doc)*
  - **First Readable Leaf (`item_leaf_01`, carved under the boss altar — tone turns quiet):** *"Ferry log, autumn crossing: salt sacks, four; pine oil, two; lanterns, twelve; passenger count—"* *(The chisel line stops mid-sentence. There is no next page.)* *(Proposal from design doc)*
  - **Old Haru (back at Hub, no joke this time):** *"…You read that, didn't you. Keep the Leaf. The road past the ridge is open when you're ready."*

---

## Part B — 8 Side Requests (`area_1`, Hand-Made, No Filler Kill Counts)

All 8 side requests pay **`20` coins** each (`8 × 20 = 160`, **`Proposal (Q15)`** from `Deliverables/balance_report.md`) and take ~`8` minutes each (`64` min total). All 8 use `giver_npc_id = npc_old_haru` so every giver resolves in `world.json` `npcs[]`, and none grant readable Leaves before `item_leaf_01` (`Decided (04_decisions D8)`).

| ID | Title | Giver | Type | Objective & Marker | EXP (`Decided D3/Q7`) | Coins (`Proposal (Q15)`) | Rewards |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `quest_side_a1_01` | **Salt-Stained Tax Tally** | `npc_old_haru` | `explore` | Find 3 weathered boundary stones along the tide pools (`marker_a1_tide_stones`) and copy their carved numeral notch marks (not a Leaf). | `155` | `20` | `2 × item_potion_small` |
| `quest_side_a1_02` | **Haru's Missing Abacus** | `npc_old_haru` | `deliver` | Retrieve Haru's cedar abacus from an abandoned ferry shack guarded by a small melee pack (`marker_a1_ferry_shack`). | `160` | `20` | `1 × item_junk_torn_ribbon` |
| `quest_side_a1_03` | **Three Bowls of Ash** | `npc_old_haru` | `puzzle` | Rotate 3 stone fox/lantern plinths around the Shore Shrine to face the dusk light (`marker_a1_plinth_ring`) to reveal a hidden cache. | `160` | `20` | `1 × item_t1_boots` *(Verdant, Proposal)* |
| `quest_side_a1_04` | **Bowing at Nothing** | `npc_old_haru` | `explore` + `kill` | Observe a cultist ritual circle in the pines (`marker_a1_pine_circle`), interrupt the caster leading it, and inspect the buried torii foundation they bowed to. | `165` | `20` | `1 × item_scroll_checkpoint` |
| `quest_side_a1_05` | **A Seam of Gold** | `npc_old_haru` | `deliver` | Bring a cracked ceramic tea cup found near the ruined watchtower (`marker_a1_watchtower`) to `shrine_hub` to learn how **Kintsugi mending** works (paid in coins per `Decided (04_decisions D6)` — no free mend). | `170` | `20` | `3 × item_potion_small` |
| `quest_side_a1_06` | **Silent Ferry Bell** | `npc_old_haru` | `puzzle` + `kill` | Ring the three coastal fog bells in low-to-high pitch order (`marker_a1_fog_bells`) and clear the two cultists drawn by the sound. | `170` | `20` | `1 × item_t1_helmet` *(Verdant, Proposal)* |
| `quest_side_a1_07` | **Margins of the Dock** | `npc_old_haru` | `explore` | Inspect 3 rows of scratched boat-hull tally notches carved under the old boathouse beams (`marker_a1_boathouse`)—pure tally counts shrinking to zero (unwritten, not a Leaf). | `175` | `20` | `2 × item_potion_small` |
| `quest_side_a1_08` | **Before the Gate Closes** | `npc_old_haru` | `kill` | Clear the summoner and escort holding the sunken stone bridge overlooking Dungeon 1 (`marker_a1_stone_bridge`) so the cave path stays clear. | `180` | `20` | `1 × item_t1_shield_buckler` *(Verdant, Proposal)* + fashion cape *(item ID `TBD`; `Proposal` — which quest gives which fashion item is Open; quest-only source `Decided (04_decisions D7)`)* |

### Sample Dialogue for Side Requests (`Proposal`; Dry Humour → Quiet Tone)

- **`quest_side_a1_01` (Salt-Stained Tax Tally):**
  - **Old Haru:** *"Before the mist rolled in, someone paid two coins a bushel for dried kelp. I'd like to verify I wasn't overcharged."*
  - **Old Haru (on return):** *"Three coins? Outrageous. Still, it's nice to know bureaucracy outlasted the apocalypse."*
- **`quest_side_a1_02` (Haru's Missing Abacus):**
  - **Old Haru:** *"Left my abacus in the north shack. A cultist picked it up and started shaking it like a rattle. Terrible form."*
  - **Old Haru (on return):** *"Two beads missing, still counts to ten. Take twenty coins—and don't tell anyone I paid you."*
- **`quest_side_a1_03` (Three Bowls of Ash):**
  - **Old Haru:** *"Three stone lanterns sit round the Shore Shrine with their faces turned to the wall. Turn them back toward the dusk—someone hid a gear chest under the third."*
  - **Knight (after turning the plinths):** *"Someone hid these in a hurry—and turned the lamps away so no one would find the shrine."*
- **`quest_side_a1_04` (Bowing at Nothing):**
  - **Old Haru:** *"They bow to an empty stump every evening at dusk. Either it's a very important stump or they forgot what used to stand there."*
  - **Knight (on return):** *"There was a torii foundation under the moss. They're copying a ritual from before the Blank Years."*
- **`quest_side_a1_05` (A Seam of Gold):**
  - **Old Haru:** *"Nothing on this island stays unbroken. Take that chipped cup to the shrine hearth—gold lacquer holds better than the original clay."*
  - **Old Haru:** *"Works on steel, too. Costs coins, though—gold lacquer doesn't fall out of the mist, and the shrine never mends for free."*
- **`quest_side_a1_06` (Silent Ferry Bell):**
  - **Old Haru:** *"Three fog bells on the headland. If you ring them right, the gulls still come back for five seconds before they remember there's no fish."*
  - **Knight (after ringing):** *"The bells cleared the mist off the cliff path—and woke two masked sentries."*
- **`quest_side_a1_07` (Margins of the Dock — tone turns quiet):**
  - **Old Haru:** *"Check the boathouse beams while you're down there. Dockhands used to notch a little boat mark for every crossing."*
  - **Knight (counting the tally notches on the final beam):** *"Thirty boat marks. Twelve. Four. One. Then just a blank beam."*
  - **Old Haru (quietly):** *"…Yeah. That's about where my memory stops, too."*
- **`quest_side_a1_08` (Before the Gate Closes):**
  - **Old Haru:** *"One of the summoning ones set up camp on the stone bridge. Keeps pulling little shadow-things out of the fog."*
  - **Old Haru (on return):** *"Bridge is clear? Good. If you're heading into that cave, buy potions first. Dead knights are terrible for my ledger."*

---

## Changelog

- **2026-12-13 (Wave 2 fixes Q1–Q6 + Lior Q3 from `07_wave2_review.md`):** Replaced "copper" with `coins` in `quest_side_a1_01` (`D7`, Q1); removed the free Kintsugi demonstration from `quest_side_a1_05`, keeping `3 × item_potion_small` (`D6`, Q2); removed all pre-Dungeon-1 readable Leaves and un-ID'd Leaf fragments/snippets and turned boathouse beams into non-Leaf tally notches so `item_leaf_01` is the first readable Leaf (`D8`, Q3); labelled the fashion cape assignment, Q15 coin split, and maiden's `"their borrowed trick … Red is older"` line as `Proposal` (Q4); changed `quest_side_a1_03` and `quest_side_a1_06` givers to `npc_old_haru` (valid `world.json` FK) and dropped `quest_side_a1_02`'s fake discount reward (Q5); moved Shrine Maiden Spirit's appearance to Dungeon 1 entry before `shrine_dungeon_1` (Q6); noted Boss 1 look as Tall Bell-Cloak Warden (`Decided (Lior, Dec 13, 07_wave2_review Q3)`).
