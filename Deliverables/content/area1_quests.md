# Area 1 Content Outline: Hub, Shore & Forest Edge, Dungeon 1 (Task 9 — Plan Row 23)

Lore-faithful outline of Area 1's **5 story steps** and **8 side requests**, leading from Old Haru's landing-permit fine in the Hub shrine through Area 1 (Shore and Forest Edge) into Dungeon 1 (First Cave).

- **EXP column:** Uses **`Decided (04_decisions D3)`** (`story 345->495` linear = `[345, 355, 365, 375, 390]` = `1,830` in Area 1; `Dungeon 1 clear = 975`; Area 1 post-dungeon `4,320`, Level 5 `+160` margin surviving 1 L4 death). Pre-D3 baseline (`330..375` / `900`) is noted in parentheses for traceability.
- **Coins column:** Exact Area 1 quest coin split from `Deliverables/balance_report.md` (`5` story = `[31, 31, 31, 31, 30]` = `154`, `8` side = `8 × 20` = `160`; **total `314` coins**; does not change under Option D).
- **Open lore untouched:** The aunt's death (Chapter 1 reveals nothing about it), what hit the Earth / who built the shrines, the Shrine Maiden Spirit's name, and Boss 1's look/name all remain **Open**. Story hooks marked `Proposal` come directly from `docs/Hakuyo-game-design.md` proposals.

---

## Pacing & Totals Summary

| Component | Count | Minutes | Decided EXP (`04_decisions D3`) | Pre-D3 Doc EXP | Quest / Clear Coins |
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
- **EXP (`Decided (04_decisions D3)`):** **`345`** *(pre-D3: `330`)* | **Coins:** `31` | **Rewards:** `2 × item_potion_small`
- **Objective & Marker:** Clear the small cultist patrol blocking the broken landing pier (`3` Tier A melee cultists) and recover Haru's stamped toll lantern (`marker_a1_pier_gate`). Teaches the 3-hit sword combo and buckler block against violet swipes.
- **Sample Dialogue:**
  - **Old Haru:** *"No ferry ticket, no landing stamp, and you dripped seawater on my dry ledger. That's a forty-coin fine."*
  - **Old Haru:** *"Empty pockets? Naturally. Go chase those skull-headed trespassers off the north pier and bring back my lantern. I'll call it a payment plan."*
  - **Knight (on returning):** *"They bowed to an empty stone before they swung at me."*
  - **Old Haru:** *"Yes, very polite right up until the swinging. Keep your buckler up for the violet ones."*

### 2. `quest_story_02` — The Dark Torii
- **Giver:** `npc_old_haru` | **Type:** `explore` + `puzzle` | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`355`** *(pre-D3: `340`)* | **Coins:** `31` | **Rewards:** Unreadable Fragment *(Leaf #0a — script still garbled)*
- **Objective & Marker:** Follow a cultist ritual circuit along the driftwood shore (`Proposal`: their dusk circuits trace old shrine routes) to locate the darkened Shore Shrine (`shrine_area_1`, `marker_a1_shore_shrine`), light its two toppled stone lanterns in order, and clear the pack guarding it (introduces dodge roll & pack spacing).
- **Sample Dialogue:**
  - **Old Haru:** *"If you're going to stand around looking solemn, go check the old torii past the driftwood. The cultists have been walking laps around it since Tuesday."*
  - **Old Haru:** *"There's a slate tucked under the floorboards. Don't bother reading it—nobody remembers those strokes anymore."*
  - **Knight (inspecting the slate):** *"(Garbled characters—yet two of the brush strokes match the hem of my aunt's scarf.)"* *(Proposal from design doc)*

### 3. `quest_story_03` — Restoring the Shore Shrine
- **Giver:** `npc_old_haru` | **Type:** `deliver` + `kill` | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`365`** *(pre-D3: `355`)* | **Coins:** `31` | **Rewards:** Unlocks `shrine_area_1` (restored at zero coin cost; warm lantern light pushes mist back), `1 × item_scroll_checkpoint`
- **Objective & Marker:** Recover the cracked offering bell carried by a Cultist Caster (`mon_cultist_caster_a`) at the forest edge (`marker_a1_bell_grove`), place it on the Shore Shrine altar (`shrine_area_1`), and restore the shrine. Teaches blocking violet caster bolts.
- **Sample Dialogue:**
  - **Old Haru:** *"One of the tall-hooded ones walked off with the shrine bell. No respect for municipal property."*
  - **Old Haru:** *"Set it back on the altar when you're done. No fee, no catch—the island just breathes a little easier when a shrine wakes up."*
  - **Knight (as the shrine glows warm):** *"The mist pulled back from the road. And the symbols on the slate… two of them just made sense."*

### 4. `quest_story_04` — The Ledger's Margin
- **Giver:** `npc_old_haru` | **Type:** `explore` + `kill` | **Minutes:** `11`
- **EXP (`Decided (04_decisions D3)`):** **`375`** *(pre-D3: `365`)* | **Coins:** `31` | **Rewards:** `1 × item_t1_ring` *(Verdant rarity, Proposal)* + Leaf entry *(dull ferry schedule)*
- **Objective & Marker:** Follow the newly lit path into the pine ridge toward the cave mouth (`marker_a1_cave_approach`), defeat the Cultist Summoner (`mon_cultist_summoner_a`) performing a dusk rite in front of the sealed torii, and inspect the carved stone lintel opening Dungeon 1 (`dungeon_1`).
- **Sample Dialogue:**
  - **Old Haru:** *"Funny thing. I flipped back in my ferry ledger to log your fine, and your landing was already written in the margin."* *(Proposal from design doc)*
  - **Old Haru:** *"Dated years before you were born. Tidy handwriting—not mine. Anyway, the cave gate's open now, if you'd rather not think about that."*
  - **Knight:** *"Who wrote it?"*
  - **Old Haru:** *"Ledger doesn't say. Just lists a fare of zero and 'one cave, overdue.'"*

### 5. `quest_story_05` — First Cave, First Leaf (`dungeon_1`)
- **Giver:** `npc_old_haru` (continues inside `dungeon_1` with `npc_shrine_maiden`) | **Type:** `clear_dungeon` | **Minutes:** `11` *(+ `22` min dungeon run)*
- **EXP (`Decided (04_decisions D3)`):** **`390`** *(pre-D3: `375`)* + Dungeon 1 clear **`975`** *(pre-D3: `900`)* | **Coins:** `30` *(+ `120` Boss 1)* | **Rewards:** **`item_leaf_01` (First Readable Leaf, `Decided (04_decisions D8)`)** + Boss 1 guaranteed Amber+ gear & large potion
- **Objective & Marker:** Enter Dungeon 1 (`dungeon_1`, `marker_d1_boss_hall`), awaken `shrine_dungeon_1` where the **Shrine Maiden Spirit** (`comp_shrine_maiden`, name Open) binds to follow and heal the Knight, fight through Tier A packs, and defeat **Dungeon 1 Boss** (`boss_dungeon_1`, look/name Open — violet blockable swipe + red dodge-only slam).
- **Sample Dialogue:**
  - **Shrine Maiden Spirit:** *"You still breathe. Stand near the lantern if you intend to keep doing so—I cannot die twice, so I will handle the mending."*
  - **Shrine Maiden Spirit (before boss hall):** *"Violet is their borrowed trick; your iron will hold it. Red is older. Do not meet red with a shield."*
  - **First Readable Leaf (carved under the boss altar — tone turns quiet):** *"Ferry log, autumn crossing: salt sacks, four; pine oil, two; lanterns, twelve; passenger count—"* *(The chisel line stops mid-sentence. There is no next page.)* *(Proposal from design doc)*
  - **Old Haru (back at Hub, no joke this time):** *"…You read that, didn't you. Keep the Leaf. The road past the ridge is open when you're ready."*

---

## Part B — 8 Side Requests (`area_1`, Hand-Made, No Filler Kill Counts)

All 8 side requests pay **`20` coins** each (`8 × 20 = 160`, matching `Deliverables/balance_report.md` Q15 split) and take ~`8` minutes each (`64` min total).

| ID | Title | Giver | Type | Objective & Marker | EXP (`Decided D3/Q7`) | Coins | Rewards / Leaf |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `quest_side_a1_01` | **Salt-Stained Tax Tally** | `npc_old_haru` | `explore` | Find 3 weathered boundary stones along the tide pools (`marker_a1_tide_stones`) and copy their tally marks. | `155` | `20` | `2 × item_potion_small` + dull tax-record Leaf snippet |
| `quest_side_a1_02` | **Haru's Missing Abacus** | `npc_old_haru` | `deliver` | Retrieve Haru's cedar abacus from an abandoned ferry shack guarded by a small melee pack (`marker_a1_ferry_shack`). | `160` | `20` | `1 × item_junk_torn_ribbon` + merchant discount unlock *(flavour, no price change)* |
| `quest_side_a1_03` | **Three Bowls of Ash** | Shrine plaque (`shrine_area_1`) | `puzzle` | Rotate 3 stone fox/lantern plinths around the Shore Shrine to face the dusk light (`marker_a1_plinth_ring`) to reveal a hidden cache. | `160` | `20` | `1 × item_t1_boots` *(Verdant, Proposal)* + Leaf fragment |
| `quest_side_a1_04` | **Bowing at Nothing** | `npc_old_haru` | `explore` + `kill` | Observe a cultist ritual circle in the pines (`marker_a1_pine_circle`), interrupt the caster leading it, and inspect the buried stone they bowed to. | `165` | `20` | `1 × item_scroll_checkpoint` + Leaf character unlock |
| `quest_side_a1_05` | **A Seam of Gold** | `npc_old_haru` | `deliver` | Bring a cracked ceramic tea cup found near the ruined watchtower (`marker_a1_watchtower`) to `shrine_hub` to learn **Kintsugi mending**. | `170` | `20` | Free first Kintsugi demonstration *(or `3 × item_potion_small`)* |
| `quest_side_a1_06` | **Silent Ferry Bell** | Driftwood mooring post (`area_1`) | `puzzle` + `kill` | Ring the three coastal fog bells in low-to-high pitch order (`marker_a1_fog_bells`) and clear the two cultists drawn by the sound. | `170` | `20` | `1 × item_t1_helmet` *(Verdant, Proposal)* |
| `quest_side_a1_07` | **Margins of the Dock** | `npc_old_haru` | `explore` | Inspect 3 scratched ferry schedules carved under the old boathouse beams (`marker_a1_boathouse`)—entries shrink from dozens of boats to zero. | `175` | `20` | Leaf fragment *(tone turns quiet)* + `2 × item_potion_small` |
| `quest_side_a1_08` | **Before the Gate Closes** | `npc_old_haru` | `kill` | Clear the summoner and escort holding the sunken stone bridge overlooking Dungeon 1 (`marker_a1_stone_bridge`) so the cave path stays clear. | `180` | `20` | `1 × item_t1_shield_buckler` *(Verdant, Proposal)* + fashion cape *(quest source `Decided (04_decisions D7)`)* |

### Sample Dialogue for Side Requests (Dry Humour → Quiet Tone)

- **`quest_side_a1_01` (Salt-Stained Tax Tally):**
  - **Old Haru:** *"Before the mist rolled in, someone paid two copper a bushel for dried kelp. I'd like to verify I wasn't overcharged."*
  - **Old Haru (on return):** *"Three copper? Outrageous. Still, it's nice to know bureaucracy outlasted the apocalypse."*
- **`quest_side_a1_02` (Haru's Missing Abacus):**
  - **Old Haru:** *"Left my abacus in the north shack. A cultist picked it up and started shaking it like a rattle. Terrible form."*
  - **Old Haru (on return):** *"Two beads missing, still counts to ten. Take twenty coins—and don't tell anyone I paid you."*
- **`quest_side_a1_03` (Three Bowls of Ash):**
  - **Carved Plinth Inscription:** *"(Three lanterns turn toward the last warm light; beneath the third lies an iron-bound chest, untouched by salt.)"*
  - **Knight:** *"Someone hid these in a hurry—and turned the lamps away so no one would find the shrine."*
- **`quest_side_a1_04` (Bowing at Nothing):**
  - **Old Haru:** *"They bow to an empty stump every evening at dusk. Either it's a very important stump or they forgot what used to stand there."*
  - **Knight (on return):** *"There was a torii foundation under the moss. They're copying a ritual from before the Blank Years."*
- **`quest_side_a1_05` (A Seam of Gold):**
  - **Old Haru:** *"Nothing on this island stays unbroken. Take that chipped cup to the shrine hearth—gold lacquer holds better than the original clay."*
  - **Old Haru:** *"Works on steel, too. Costs coins, though. Gold doesn't fall out of the mist."*
- **`quest_side_a1_06` (Silent Ferry Bell):**
  - **Old Haru:** *"Three fog bells on the headland. If you ring them right, the gulls still come back for five seconds before they remember there's no fish."*
  - **Knight (after ringing):** *"The bells cleared the mist off the cliff path—and woke two masked sentries."*
- **`quest_side_a1_07` (Margins of the Dock — tone turns quiet):**
  - **Old Haru:** *"Check the boathouse beams while you're down there. Dockhands used to scratch the daily crossings into the pine."*
  - **Knight (reading the final beam):** *"Thirty boats. Twelve. Four. One. Then just a date, and the wood is blank."*
  - **Old Haru (quietly):** *"…Yeah. That's about where my memory stops, too."*
- **`quest_side_a1_08` (Before the Gate Closes):**
  - **Old Haru:** *"One of the summoning ones set up camp on the stone bridge. Keeps pulling little shadow-things out of the fog."*
  - **Old Haru (on return):** *"Bridge is clear? Good. If you're heading into that cave, buy potions first. Dead knights are terrible for my ledger."*
