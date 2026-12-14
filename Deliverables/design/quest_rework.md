# Hakuyō — Chapter 1 Quest Rework Design Doc

> **Status: Design Proposal.** Decided since it was written: OD-1 (sword in story quest 2) and OD-9 (keep 24 side quests, fall back to 16), the answers D92 to D99 on the cultists, the world, the hero's title, the bosses, Haru and the half-legible script, weapons as equipped items (D91), and blocking only with the shield (D103). **OD-2 to OD-8 are still open.**
>
> **Scope:** Design only (no code, scene, asset, or git edits). Reworks Chapter 1's **15 story quests**, **24 side quests**, **hero motivation**, **weapon/shield progression**, **quest givers** (adding world objects), and **naming clashes** into one coherent plan aligned with `D14–D90` (`AntigravityInbox/04_decisions.md`), `Deliverables/content/fresh_eyes_review.md`, and `Deliverables/design/playtest_fixes_spec.md`.

---

## 0. Locked Rules & Phase 2 Numbers Baseline

Every quest, unlock, and reward below obeys these fixed rules:

- **Weapon & Shield Progression (`D82`, `D83`, `D33`, `D64`, `D66`, `D91`, `D100`):**
  1. **Start (Story 1 → mid-Story 2):** **Fists only.** Both equipment slots are empty, so no sword or buckler shows (not even sheathed on the back). **No block** until the shield (`D103`): survive by dodging. Fists deal **`0.7× / 0.85× / 1.7×`** weapon hit (`D33`), noticeably weaker than the sword. Haru's shop and loot tables exclude swords and shields until the hero has them (`D64`, `D66`).
  2. **Sword Earned (`quest_story_02`, restoring Pine Shore Shrine, ~20–25 min in; `D100`):** `Game.grant_item` gives **`item_t1_weapon_sword` (Verdant)** and equips it: sword combat (`1.0× / 1.2× / 2.4×`), sword in hand or on the back, **`Crescent`** (`D83`), swords in shop and loot.
  3. **Shield Earned (`quest_story_05`, from Shiori at `Tide Cave Shrine`, before Boss 1):** grants and equips **`item_t1_shield_buckler` (Verdant)**: the buckler shows, **`+4` physical Defense (`D90`)**, **`+1` max HP (`D5`)** and **`Shield Counter`** (`D83`, at L4 or with the shield if later), and shields in shop and loot. **Blocking starts here**, with the Guard Meter (`D89`, `D103`).
  4. **Permanent Combat Arena (`D81`):** Stays fully armed (sword, shield, guard meter, and fists toggle) at all times for combat testing, independent of story save flags.
- **Current Combat & Phase 2 Math (`D84–D90`):**
  - **Combat formulas (`D89`, `D90`):** Crit `3%` / `1.25×` → subtract Physical Defense (`1` base, `+4` with shield; min `1` damage) → blocked hits drain full post-Defense damage from the **Guard Meter** (`1.0×` max HP, `0` HP chip, `0.5 s` stagger on break, usable again at `30%`, `2 s` delay + `4 s` refill); Boss red slams bypass block.
  - **EXP & Level Totals (`D86`):** Kills **`2 / 4 / 6`** EXP (`180 / 230 / 290` kills = `360 / 920 / 1,740` = **`3,020`**); Story **`6,300`** (`345 → 495`); Side **`4,620`** (`155 → 230`); Dungeon clears **`975 / 1,300 / 1,550`** = **`3,825`**; **Chapter 1 total = `17,765`** (L10 cap `15,260`, `+2,505` margin). Area totals: **Area 1 = `4,500` (L5, `+340`)**, **Area 2 = `10,360` (L8, `+660`)**, **Area 3 = `17,765` (L10, `+2,505`)**.
  - **Death penalty (`D86`):** **`5%`** of current level's bar, never de-levels (`-40` at L1, `-66` at L4, `-108` at L7, `-151` at L9).
  - **Level 7 weapon hit (`D86`):** **`7–13`** (fixes L6/L7 flat spot). **`Ground Slam`** moves to **Level 6** (`D86`); `Aggro Call` (renamed `Bell Call`) new level is open (see OD-4).
  - **Economy (`D65`, `D87`, `D88`):** Coins auto-collect on walk-over (`D88`); Area coin totals stay `650 / 1,360 / 2,610 = 4,620` (`D65`); Kintsugi mends capped by gear tier `1 / 2 / 3` with weapon/shield affixes restricted to weapon/shield slots (`D87`); Area 1 quests give only **2** free Verdant armour slots (Ring + Boots) so Haru's Tier 1 Helmet (`25` c) and Chest (`25` c) stay meaningful (`D88`).

---

## 1. Fixing the Weak Chapter 1 Motivation (From Minute 1)

### The Problem (`fresh_eyes_review.md` §2 & §5)
Previously, the hero woke up with no personal hook, got hit with a comedy 40-coin permit fine, and ran chores for a dock clerk for hours while every personal mystery (the aunt, the impact, the evil, the first Leaf) stayed locked away until Chapter 2.

### The Fix — Active Personal Hook in Quest 1 (Keeping `D14–D18` Intact)
Give the hero a clear, urgent **personal reason to care in the very first 60 seconds**, without spoiling who killed his aunt (`D16`), what fell from the sky (`D14`), or the evil's name (`D18`):

1. **Opening Beach Beat (`Haru's Landing` South Shore Wreck, `D15`):**
   - The hero wakes on wet sand beside splintered ferry planks, **empty-handed** (no sword, no shield — explains fists-only start naturally!).
   - In his pocket is **his aunt's salt-stained crossing note** (readable in the opening dialogue box):
     > *"Take the ferry to Haru's Landing when I am gone. Ask the clerk for the crossing under my name—the one left blank. Keep your scarf on; the shrines will know the weave."*
   - His **patterned red scarf** (matching the island's old shrine script, `D22`) is now his visible anchor to her from frame one.
2. **Haru's Pier Confrontation (`quest_story_01`):**
   - Haru's dry-humour **40-coin landing fine** stays — *now it is an obstacle to what the hero actually wants!*
   - The hero shows his aunt's note and asks to see the old ferry ledger. Haru glances at the handwriting, freezes for half a beat (he recognizes her script, `D17`), covers it with dry clerk grumbling (*"No stamp, no ledger access—my cedar ferry stamp is on the north pier with three skull-headed trespassers"*), and sends the hero bare-handed to fetch it.
   - **Now the hero isn't working off a random fine — he is earning access to his aunt's erased history.**
3. **Chapter 1 Emotional Payoff (Without Breaking `D16`):**
   - **Quest 2 (`Pine Shore Shrine`):** Waking the shrine makes strokes on the floorboard slate glow in the exact pattern of his aunt's scarf — proving she came from this island.
   - **Quest 4 (*The Ledger's Margin*):** Haru finally opens the ledger and shows the hero's arrival written years before his birth in her hand (`D17`).
   - **Areas 2 & 3 (`item_leaf_01` → `item_leaf_03`):** Each dungeon's Leaf reveals **who his aunt was** — a former shrine keeper who helped erase the island's records to keep the nameless hunger out (`D21`) and left a single un-erased breadcrumb so he could finish relighting the shrines. **Who killed her (`D16`) and what the Falling Star / Unwritten truly are (`D14`, `D18`) remain Chapter 2+ mysteries.**

---

## 2. Chapter 1 Story Quest Chain (15 Quests in Order)

> **Sword timing (decided, `D100`):** discovering and restoring `Pine Shore Shrine` are merged into **`quest_story_02`** (~22 min in), so the sword arrives in the second story quest and `quest_story_03` is the hero's first sword fight against a Cultist Caster.
>
> **Writing rules (`D93`, `D98`, `D99`):** Chapter 1 only hints at what the cultists are (a white leaf on death, rare whispers after the first Leaf, one Haru line late in Area 3). Haru's jokes thin out and turn sad by Area 3. Tag words the island has lost so they can show blank, but never in goals, rewards or anything the player must act on.

### Area 1 — `Haru's Landing`, `Pine Shore` & `Tide Cave` (L1 → L5, `1,830` Story EXP + `975` D1 Clear = `2,805`; Total Area 1 = `4,500` EXP, `650` Coins)

| # | Quest ID & Title | Giver → Turn-In | Location / Landmarks | Goal & Combat Beat | EXP (`D86`) | Coins (`D65`) | Rewards & Unlocks |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| **1** | `quest_story_01`<br>**The Blank Crossing** *(was: Unpermitted Arrival)* | `npc_old_haru` → `npc_old_haru` | `Haru's Landing` south beach wreck → `Pine Shore` north pier (`marker_a1_pier_gate`) | Wake empty-handed with aunt's note (`D15`), confront Haru for ledger access, clear 3 melee cultists **with fists only** (`0.7×/0.85×/1.7×`), and recover Haru's **cedar ferry stamp**. Teaches the **3-hit fist combo and dodge roll (`Space`)**. | `345` | `31` | `2 × Small Potion`. Unlocks `Pine Shore` road & Wave 1 side quests (`a1_01`, `a1_02`). |
| **2** | `quest_story_02`<br>**The Dark Torii & Pine Shore Shrine** | `npc_old_haru` → `obj_shrine_area_1` *(auto-completes at altar)* | `Pine Shore` driftwood shore → `Pine Shore Shrine` (`shrine_area_1`) | Haru stalls on the ledger until the shore torii is checked. Follow dusk cultist circuit (`D22`) bare-handed, clear the guarding melee pack, relight the 2 toppled stone lanterns, and restore **`Pine Shore Shrine`**. Floorboard slate glows matching the aunt's scarf weave. | `355` | `31` | **★ SWORD EARNED ★** `1 × Driftwood Short-Blade` (`item_t1_weapon_sword`, Verdant, laid at the awakened shrine). **Unlocks:** Sword combat (`1.0×/1.2×/2.4×`), sword visible on model, **`Crescent` skill (`D83`)**, swords in Haru's shop & loot (`D64`/`D66`), `Pine Shore Shrine` checkpoint, mist clears north, Wave 2 side quests (`a1_03`–`a1_05`). |
| **3** | `quest_story_03`<br>**The Stolen Resonance** | `obj_shrine_area_1` *(or `npc_old_haru`)* → `obj_shrine_area_1` | `Pine Shore` Bell Grove (`marker_a1_bell_grove`) → `Pine Shore Shrine` | A `Cultist Caster` has carried off the shrine's cracked bronze bell to choke its new light. First true **sword + `Crescent` combat quest** (still **no shield**; teaches dodging violet bolts, since there is no block yet, and closing distance with `Dash` at L2). Return the bell to the shrine altar. | `365` | `31` | `1 × Return Ofuda` (`item_scroll_checkpoint`). Stabilizes `Pine Shore Shrine` warmth, opens Pine Ridge trail, unlocks Wave 3 side quests (`a1_06`–`a1_08`). |
| **4** | `quest_story_04`<br>**The Ledger's Margin** | `npc_old_haru` → `npc_old_haru` | `Haru's Landing` → Pine Ridge & `Tide Cave` mouth (`marker_a1_cave_approach`) | Haru keeps his word and opens the ledger: the hero's arrival is written years before his birth in his aunt's handwriting (`D17`: *"Fare: zero. One cave, overdue"*). Haru deflects. Hero fights through the ridge with sword + `Whirlwind` (L3), defeats the first `Cultist Summoner` + `Bound Shades`, and unseals the `Tide Cave` torii. | `375` | `31` | `1 × Driftwood Ring` (`item_t1_ring`, **Verdant**, 1 of 2 free Area 1 armour/ring slots per `D88`). Opens **`Tide Cave` (`dungeon_1`)**. |
| **5** | `quest_story_05`<br>**Tide Cave, First Leaf** | `npc_old_haru` → `npc_shrine_maiden` (Shiori) → `npc_old_haru` | `Tide Cave` (`dungeon_1`: entrance → `Tide Cave Shrine` → Boss Hall) | Enter `Tide Cave`; **Shiori** (`D23`) binds as immortal healer. Reach **`Tide Cave Shrine`** before the boss hall: Shiori gives the hero the **Shield** and speaks her `D24` warning (*"Violet is their borrowed trick; your ward will hold it. Red is older..."*). Clear tidal chambers, defeat **`Bell Warden`**, Shiori's fellow keeper, whom she speaks of once after the fight (`D97`) (`1,800` HP; violet swipes + `3.5 m` red slam; Burn on the slam is OD-8, still open), claim **`item_leaf_01`** (unfinished autumn ferry log — Haru stops joking). | `390` + **`975`** D1 clear | `30` + `120` boss | **★ SHIELD EARNED (at `Tide Cave Shrine`, before Boss 1) ★** `1 × Driftwood Buckler` (`item_t1_shield_buckler`, Verdant, `+4` DEF `D90`, `+1` HP `D5`). **Unlocks:** the buckler on the block, **`Shield Counter`** (`D83`), shields in shop/loot (`D64`/`D66`), **`item_leaf_01` (First Readable Leaf, `D8`)**, Boss 1 Amber+ gear & Large Potion (`D66`), and **Area 2 (`Mist Terraces`)**. |

*Side-quest wave gating (`fresh_eyes_review.md` §5):* Only `a1_01` & `a1_02` appear before `quest_story_02` so completionists earn the **Sword** right on schedule (~20–25 min in) rather than grinding 8 bare-handed errands first!

---

### Area 2 — `Mist Terraces` & `Sunken Temple` (L5 → L8, `2,100` Story EXP + `1,300` D2 Clear = `3,400`; Cumulative = `10,360` EXP, `1,360` Area Coins)

*Narrative arc:* Now fully equipped (sword, shield, `Shield Counter`, and `Ground Slam` at L6 per `D86`), the hero follows the unfinished ferry log up into the flooded rice-terrace cliffs (`Mist Terraces`). Restored shrines reveal a few more characters of the aunt's script (`D22`), pointing to the submerged shrine-keepers' archive inside `Sunken Temple` — **fought solo without Shiori** (`docs/Hakuyo-game-design.md` L108).

| # | Quest ID & Title | Giver → Turn-In | Location / Landmarks | Goal & Combat Beat | EXP (`D86`) | Coins (`D65`) | Rewards & Unlocks |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| **6** | `quest_story_06`<br>**Above the Tide Line** | `npc_old_haru` → `obj_a2_terrace_gate` *(or Shiori at restored shrine)* | `Haru's Landing` → `Mist Terraces` lower steps (`marker_a2_entry`) | Haru admits the autumn ferry in `item_leaf_01` sailed up-coast to the terrace locks — and never came back. Ascend into `Mist Terraces`, clear the first Tier B melee + caster ambush guarding the terrace sluice gate, and inspect the half-readable lock inscription. | `400` | `57` | `2 × Medium Potion`. Unlocks `Mist Terraces` upper trail & Wave 1 Area 2 side quests (`a2_01`–`a2_03`). |
| **7** | `quest_story_07`<br>**The Drowned Lanterns** | `obj_a2_terrace_gate` → `obj_shrine_area_2` | `Mist Terraces` central pools → `Mist Terraces Shrine` (`shrine_area_2`) | Cultists have sunk the terrace shrine's three brass brazier weights into the flooded paddies to keep the shrine dark. Recover the weights from Tier B packs (first mixed Melee + Caster + Summoner pack) and restore **`Mist Terraces Shrine`**. | `410` | `57` | `1 × Return Ofuda`. Restores `Mist Terraces Shrine` (checkpoint + Kintsugi + mist clears to temple causeway); unlocks Wave 2 side quests (`a2_04`–`a2_06`). |
| **8** | `quest_story_08`<br>**Her Name in the Slate** | `obj_shrine_area_2` *(Shiori spirit echo if OD-6 = A)* → `npc_old_haru` | `Mist Terraces` ruined keeper's hut (`marker_a2_keeper_hut`) → `Haru's Landing` | Follow the awakened shrine's light to a collapsed hillside cottage matching the hero's childhood home. Clear the cultist searchers and recover an unburned **shrine-keeper's seal** carrying the hero's aunt's scarf pattern. Haru confirms she once kept the shrines here before fleeing the island with a baby. *(Still zero reveal on her death, `D16`.)* | `420` | `57` | `1 × Tier 2 Ring` (`item_t2_ring`, Verdant). Unlocks Wave 3 side quests (`a2_07`, `a2_08`). |
| **9** | `quest_story_09`<br>**The Three Sluices** | `obj_shrine_area_2` → `obj_a2_temple_seal` | `Mist Terraces` spillway (`marker_a2_sluices`) → `Sunken Temple` door | Lower the three terrace floodgates held by Tier B caster/summoner squads to drain the steps into `Sunken Temple`, testing `Ground Slam` (L6, `D86`) against packs. | `430` | `57` | `2 × Medium Potion` + `1 × Return Ofuda`. Opens **`Sunken Temple` (`dungeon_2`)**. |
| **10** | `quest_story_10`<br>**Sunken Temple, Second Leaf** | `obj_a2_temple_seal` → `npc_old_haru` | `Sunken Temple` (`dungeon_2`: `Sunken Temple Shrine` → Boss Hall) | Solo dungeon (`docs/Hakuyo-game-design.md` L108 — Shiori cannot leave `Tide Cave`). Fight through Tier B rooms, awaken `Sunken Temple Shrine`, and defeat **`Lantern Priest`** *(renamed from `Lantern Abbot`, see §5)* (`3,000` HP; 3-bolt violet spread rewarding Guard Meter + `Shield Counter` + red slam). Claim **`item_leaf_02`** (an edict signed by the shrine keepers—including the aunt's seal—ordering all names scraped from the island's stones so the hunger goes blind). | `440` + **`1,300`** D2 clear (`D86`) | `56` + `220` boss | **`item_leaf_02` (Second Readable Leaf)** + **`item_fashion_outfit_dusk`** (`D60`) + Boss 2 Amber+ gear & Large Potion (`D66`). **Dings Level 8 (`D86`!)** and opens **Area 3 (`Torii Heights`)**. |

---

### Area 3 — `Torii Heights` & `Blank Sanctum` (L8 → L10, `2,370` Story EXP + `1,550` D3 Clear = `3,920`; Cumulative = `17,765` EXP, `2,610` Area Coins)

*Narrative arc:* With `item_leaf_02` decoded, the tone is fully somber (`D20`, `D22`). The hero climbs the broken avenue of red torii gates toward the island's summit (`Torii Heights`) to relight the final outer shrine and break the cult's grip on `Blank Sanctum`, where the erased history was sealed away.

| # | Quest ID & Title | Giver → Turn-In | Location / Landmarks | Goal & Combat Beat | EXP (`D86`) | Coins (`D65`) | Rewards & Unlocks |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| **11** | `quest_story_11`<br>**The Red Avenue** | `npc_old_haru` → `obj_a3_torii_arch` | `Haru's Landing` → `Torii Heights` lower torii stairs (`marker_a3_stairs`) | Haru—quiet, no jokes left—hands over the last unstamped ferry manifest and points up the cliff road: *"If the summit shrine stays dark, the mist takes the pier by winter."* Fight up the broken torii steps through the first Tier C cultist packs. | `450` | `96` | `2 × Large Potion`. Unlocks `Torii Heights` cliffside & Wave 1 Area 3 side quests (`a3_01`–`a3_03`). |
| **12** | `quest_story_12`<br>**The Unspoken Road** | `obj_a3_torii_arch` → `obj_shrine_area_3` | `Torii Heights` cliff ridge → `Torii Heights Shrine` (`shrine_area_3`) | Break three cultist dusk-rite circles blocking the ridge, recover the ridge hearthstone, and restore **`Torii Heights Shrine`**. Looking back from the summit, all three outer shrines glow warm through the dusk mist. | `465` | `96` | `2 × Return Ofuda`. Restores `Torii Heights Shrine` (checkpoint + Kintsugi); unlocks Wave 2 side quests (`a3_04`–`a3_06`). |
| **13** | `quest_story_13`<br>**What Was Cut Away** | `obj_shrine_area_3` → `obj_a3_chisel_wall` | `Torii Heights` cliff archive (`marker_a3_chisel_wall`) | Inspect the scraped cliffside tablets where the keepers chiseled away the island's own name (`D18`, `D21`), fending off a 2-wave Tier C caster + summoner ambush trying to stop the hero from reading the untouched edge. | `475` | `96` | `1 × Tier 3 Boots` (`item_t3_boots`, Verdant). Unlocks Wave 3 side quests (`a3_07`, `a3_08`). |
| **14** | `quest_story_14`<br>**The Unsealed Threshold** | `obj_a3_chisel_wall` → `obj_a3_sanctum_gate` | `Torii Heights` summit causeway (`marker_a3_sanctum_gate`) | Defeat the twin Tier C summoner-and-caster wardens holding the summit bridge to break the violet barrier over `Blank Sanctum` (tests full L8–L9 kit including `Burst` at L9). | `485` | `96` | `2 × Large Potion` + `1 × Return Ofuda`. Opens **`Blank Sanctum` (`dungeon_3`)**. |
| **15** | `quest_story_15`<br>**Blank Sanctum, Third Leaf** | `obj_a3_sanctum_gate` → `npc_old_haru` | `Blank Sanctum` (`dungeon_3`: `Blank Sanctum Shrine` → Final Boss Hall) | Final solo dungeon of Chapter 1. Awaken `Blank Sanctum Shrine`, push through Tier C halls, and defeat **`Many-Masked`** (`4,800` HP; 3-phase rotation of swipes, violet waves, `Bound Shades`, and `status_slow` red slam). Claim **`item_leaf_03`** — the aunt's final sealed note explaining *why* she sent him back to relight the island's network, ending with a torn line pointing across the water to the next island (Chapter 2 hook; her killer and the Falling Star stay hidden per `D14`, `D16`, `D18`). Return to Haru's Landing for the Chapter 1 closing beat. | `495` + **`1,550`** D3 clear (`D86`) | `96` + `400` boss | **`item_leaf_03` (Chapter 1 Finale Leaf)** + **`item_fashion_skin_seam`** (`D60`) + Boss 3 Amber/Crimson (`60/40`) gear & Large Potion (`D66`). **Reaches Level 10 (`17,765` total EXP)**; completes Chapter 1. |

---

## 3. All Chapter 1 Side Quests (24 Hand-Made Requests With Rewards)

### Area 1 Side Quests — `Pine Shore` (`1,335` EXP, `160` Coins = `8 × 20`)

> **Important `D88` / `D67` / `fresh_eyes_review.md` fixes applied here:**
> - **Only 1 free armour slot in Area 1 side quests (`Boots` on `a1_03`),** paired with `Ring` on `quest_story_04` = **2 free slots total (`D88`)**, leaving **Helmet (`25` c) & Chest (`25` c)** as genuine purchases from Old Haru!
> - **`quest_side_a1_06` & `quest_side_a1_08` replacement rewards proposed** (replacing removed Helmet & Chest/Buckler).
> - **`quest_side_a1_02` junk reward fixed** (replaced 2-coin `item_junk_torn_ribbon` with useful consumables).
> - **No pre-D1 readable Leaves (`D8`), no free Kintsugi mend (`D6`), and wave-gated (`W1/W2/W3`)** so players reach the sword in `quest_story_02`.

| ID & Title | Wave | Giver → Turn-In | Type | Goal & Landmark | EXP (`D86`) | Coins (`D65`) | Reward |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `quest_side_a1_01`<br>**Salt-Stained Tax Tally** | W1 *(after S1)* | `obj_hub_notice_board` → `npc_old_haru` | `explore` | Copy carved numeral notch marks (not a Leaf) on 3 tide-pool stones (`marker_a1_tide_stones`). Haru grumbles over "two coins / three coins" kelp tax (`D7`). *(Tighten dialogue: drop "outlasted the apocalypse" → "outlasted the ferry".)* | `155` | `20` | `2 × Small Potion` (`item_potion_small`) |
| `quest_side_a1_02`<br>**Haru's Missing Abacus** | W1 *(after S1)* | `npc_old_haru` → `npc_old_haru` | `deliver` + `kill` | Recover Haru's cedar abacus from a melee cultist pack shaking it like a rattle at the north ferry shack (`marker_a1_ferry_shack`). | `160` | `20` | **`1 × Return Ofuda` + `1 × Small Potion`** *(Proposal: replaces 2-coin `item_junk_torn_ribbon`)* |
| `quest_side_a1_03`<br>**Three Bowls of Ash** | W2 *(after S2)* | `obj_a1_plinth_ring` → `auto` *(world discovery — no Haru spoiler!)* | `puzzle` | Rotate 3 stone fox/jizō plinths around `Pine Shore Shrine` toward the dusk light (`marker_a1_plinth_ring`) to unseal a hidden cache. | `160` | `20` | **`1 × Driftwood Boots`** (`item_t1_boots`, **Verdant**, 2nd of 2 free Area 1 armour/ring slots per `D88`) |
| `quest_side_a1_04`<br>**Bowing at Nothing** | W2 *(after S2)* | `npc_old_haru` → `npc_old_haru` | `explore` + `kill` | Interrupt a `Cultist Caster`'s dusk ritual in the pines (`marker_a1_pine_circle`) and inspect the moss-buried torii foundation they bow to (`D22`). | `165` | `20` | `1 × Return Ofuda` (`item_scroll_checkpoint`) |
| `quest_side_a1_05`<br>**A Seam of Gold** | W2 *(after S2)* | `npc_old_haru` → `obj_shrine_hub` *(then Haru)* | `deliver` | Bring Haru's cracked teacup from the ruined watchtower (`marker_a1_watchtower`) to `Haru's Landing Shrine` to learn **Kintsugi mending** (mends the teacup visually as a story prop; gear mending remains paid in coins per `D6` & tier-capped per `D87`). | `170` | `20` | `3 × Small Potion` (`item_potion_small`) |
| `quest_side_a1_06`<br>**Silent Ferry Bell** | W3 *(after S3)* | `obj_a1_fog_bells` → `auto` *(world discovery)* | `puzzle` + `kill` | Ring the 3 headland fog bells in low-to-high pitch order (`marker_a1_fog_bells`) and defeat 2 cultists drawn out of the mist. | `170` | `20` | **★ PROPOSED REPLACEMENT (`D88`) ★**<br>**`2 × Return Ofuda` + `1 × Medium Potion`** *(value 40 c; replaces removed Helmet without touching Haru's shop)* |
| `quest_side_a1_07`<br>**Margins of the Dock** | W3 *(after S3)* | `obj_a1_boathouse_beams` → `npc_old_haru` | `explore` | Count shrinking boat-hull tally notches (`30 → 12 → 4 → 1 → blank beam`, non-Leaf) under the old boathouse beams (`marker_a1_boathouse`); Haru goes quiet. | `175` | `20` | `2 × Small Potion` + `1 × Medium Potion` |
| `quest_side_a1_08`<br>**Before the Gate Closes** | W3 *(after S3)* | `npc_old_haru` → `npc_old_haru` | `kill` *(set-piece)* | Hold the sunken stone bridge overlooking `Tide Cave` (`marker_a1_stone_bridge`) against a **2-wave dusk ambush** (melee + caster vanguard, then a named Bridge Cantor summoner — distinct from Story 4!). | `180` | `20` | **★ PROPOSED REPLACEMENT (`D88`) + `D60` ★**<br>**`item_fashion_cape_pine`** (`D60`) + **`1 × Large Potion` + `2 × Medium Potion`** *(value 40 c boss-prep kit; replaces removed Buckler/Chest)* |

---

### Area 2 Side Quests — `Mist Terraces` (`1,540` EXP, `304` Coins = `8 × 38`)

*Economy rule (extends `D88` philosophy):* At most **2** free Verdant Tier 2 armour slots across Area 2 (Ring in `quest_story_08` + Helmet in `a2_06`), leaving Tier 2 Weapon (`200` c), Shield (`130` c), Chest (`80` c), and Boots (`80` c) as meaningful purchases from Haru. `quest_side_a2_08` awards **`item_fashion_hat_ferry`** (`D60`).

| ID & Title | Wave | Giver → Turn-In | Type | Goal & Landmark | EXP (`D86`) | Coins (`D65`) | Reward |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `quest_side_a2_01`<br>**Dry Rice, Wet Stone** | W1 *(after S6)* | `obj_hub_notice_board` → `npc_old_haru` | `explore` | Check 3 terraced water-gauge posts (`marker_a2_gauges`) to see which channels still drain toward the landing. | `180` | `38` | `2 × Medium Potion` |
| `quest_side_a2_02`<br>**The Unfinished Offering** | W1 *(after S6)* | `obj_a2_roadside_jizo` → `auto` | `deliver` + `kill` | Recover 3 weathered stone offering bowls scattered by Tier B melee cultists (`marker_a2_orchard`) and set them back before the mossy jizō statue. | `185` | `38` | `1 × Return Ofuda` + `1 × Medium Potion` |
| `quest_side_a2_03`<br>**Choir of the Mist** | W1 *(after S6)* | `npc_old_haru` → `npc_old_haru` | `kill` | Silence two Tier B `Cultist Casters` ringing cracked wind-chimes on the cliff overlook (`marker_a2_chime_ledge`) whose noise is luring cultists down toward the pier. | `190` | `38` | `2 × Medium Potion` |
| `quest_side_a2_04`<br>**Four Mirrors of Water** | W2 *(after S7)* | `obj_a2_mirror_pool` → `auto` | `puzzle` | Align 4 reflecting stone sluice plates around the terrace reflecting pond (`marker_a2_mirror_pool`) so the dusk sky reflects unbroken into a hidden alcove. | `190` | `38` | `2 × Return Ofuda` + `1 × Large Potion` |
| `quest_side_a2_05`<br>**The Carpenter's Chisel** | W2 *(after S7)* | `npc_old_haru` → `npc_old_haru` | `deliver` | Retrieve the island shrine-carpenter's iron chisel from the flooded workshop (`marker_a2_workshop`) — Haru remembers the carpenter's work but can no longer remember his name. | `195` | `38` | `3 × Medium Potion` |
| `quest_side_a2_06`<br>**Echoes in the Mill** | W2 *(after S7)* | `obj_a2_mill_wheel` → `auto` | `puzzle` + `kill` | Unjam the terrace waterwheel (`marker_a2_mill_wheel`) and clear the Tier B pack + caster sheltering inside the millhouse. | `195` | `38` | **`1 × Tier 2 Helmet`** (`item_t2_helmet`, **Verdant** — 2nd of 2 free Area 2 armour/ring slots) |
| `quest_side_a2_07`<br>**Names on the Bridge** | W3 *(after S8)* | `obj_a2_bridge_plaque` → `npc_old_haru` | `explore` | Inspect 3 chiseled-out family plaques along the high terrace footbridge (`marker_a2_bridge_plaque`); every surname is scraped smooth, leaving only dates. Haru goes quiet. | `200` | `38` | `2 × Return Ofuda` + `1 × Medium Potion` |
| `quest_side_a2_08`<br>**The Ferryman's Wager** | W3 *(after S8)* | `npc_old_haru` → `npc_old_haru` | `kill` *(set-piece)* | Clear the Tier B summoner + twin-caster ritual camp blocking the old upper ferry lookout (`marker_a2_ferry_lookout`) and recover the lost ferryman's sedge hat. | `205` | `38` | **`item_fashion_hat_ferry`** (`D60`) + `1 × Large Potion` |

---

### Area 3 Side Quests — `Torii Heights` (`1,745` EXP, `512` Coins = `8 × 64`)

*Economy rule:* At most **2** free Verdant Tier 3 armour slots across Area 3 (Boots in `quest_story_13` + Chest in `a3_06`), leaving Tier 3 Weapon (`600` c), Shield (`400` c), Helmet (`250` c), and Ring (`250` c) + 3-mend Kintsugi (`D87`) as major late-Chapter coin sinks!

| ID & Title | Wave | Giver → Turn-In | Type | Goal & Landmark | EXP (`D86`) | Coins (`D65`) | Reward |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `quest_side_a3_01`<br>**The Last Tally Stone** | W1 *(after S11)* | `obj_hub_notice_board` → `npc_old_haru` | `explore` | Check the 3 summit boundary stones (`marker_a3_boundary`) — all three were deliberately overturned facing into the earth. | `205` | `64` | `2 × Large Potion` |
| `quest_side_a3_02`<br>**Salt for the Threshold** | W1 *(after S11)* | `obj_shrine_area_3` *(or `npc_old_haru`)* → `obj_shrine_area_3` | `deliver` + `kill` | Recover 3 sealed salt jars from a Tier C cultist camp on the broken stairway (`marker_a3_salt_camp`) and place them along the outer torii steps. | `210` | `64` | `2 × Return Ofuda` + `1 × Large Potion` |
| `quest_side_a3_03`<br>**Cold Braziers** | W1 *(after S11)* | `obj_a3_cliff_brazier` → `auto` | `puzzle` + `kill` | Relight 3 cliffside signal braziers (`marker_a3_braziers`) in windward order while fending off a Tier C melee ambush. | `215` | `64` | `2 × Large Potion` |
| `quest_side_a3_04`<br>**The Bell That Wouldn't Ring** | W2 *(after S12)* | `obj_a3_cracked_belfry` → `auto` | `explore` + `kill` | Clear the Tier C casters nesting in the collapsed summit belfry (`marker_a3_belfry`) and inspect the clapper bound in red cord. | `215` | `64` | `2 × Return Ofuda` + `1 × Large Potion` |
| `quest_side_a3_05`<br>**Ledger of the Unnamed** | W2 *(after S12)* | `npc_old_haru` → `npc_old_haru` | `deliver` | Retrieve an iron lockbox from the cliffside gatehouse (`marker_a3_gatehouse`) containing blank passenger manifests from the year the ferries stopped. | `220` | `64` | `3 × Large Potion` |
| `quest_side_a3_06`<br>**Warden of the Steps** | W2 *(after S12)* | `obj_a3_step_monument` → `auto` | `kill` *(set-piece)* | Defeat a Tier C summoner-led vanguard holding the upper torii courtyard (`marker_a3_courtyard`) to unseal a keeper's cache. | `225` | `64` | **`1 × Tier 3 Chest`** (`item_t3_chest`, **Verdant** — 2nd of 2 free Area 3 armour slots) |
| `quest_side_a3_07`<br>**The Scarf's Loom** | W3 *(after S13)* | `obj_a3_ruined_loom` → `npc_old_haru` | `explore` | Inspect the ruined weaving frame in the summit caretaker's shack (`marker_a3_loom`) where red thread matching the hero's scarf is still tied to the shuttle. | `225` | `64` | `2 × Return Ofuda` + `2 × Large Potion` |
| `quest_side_a3_08`<br>**Before the Sanctum Sleeps** | W3 *(after S13)* | `obj_shrine_area_3` → `obj_shrine_area_3` | `kill` *(set-piece)* | Hold the summit altar against a **2-wave Tier C gauntlet** (melee + casters, then summoner + escort) to keep the path to `Blank Sanctum` clear. | `230` | `64` | `3 × Large Potion` + `3 × Return Ofuda` *(finale boss-prep kit; `D60` weapon skin stays on Boss 3)* |

### Phase 2 (`D86`) & Coin (`D65`) Math Verification

| Area | Story EXP | Side EXP | Kill EXP (`2/4/6`) | Dungeon Clear (`D86`) | Area Total EXP | Cumulative EXP (Level) | Area Coins (`D65`) |
| --- | ---: | ---: | ---: | ---: | ---: | --- | ---: |
| **Area 1 (`Pine Shore` / `Tide Cave`)** | `1,830` | `1,335` | `360` (`180×2`) | `975` | `4,500` | **`4,500`** (**L5**, `+340`) | `650` |
| **Area 2 (`Mist Terraces` / `Sunken Temple`)** | `2,100` | `1,540` | `920` (`230×4`) | `1,300` | `5,860` | **`10,360`** (**L8**, `+660`) | `1,360` |
| **Area 3 (`Torii Heights` / `Blank Sanctum`)** | `2,370` | `1,745` | `1,740` (`290×6`) | `1,550` | `7,405` | **`17,765`** (**L10**, `+2,505`) | `2,610` |
| **Chapter 1 Total** | **`6,300`** | **`4,620`** | **`3,020`** | **`3,825`** | **`17,765`** | **L10 cap `15,260`** *(Story-only: `13,145` = L9)* | **`4,620`** |

---

## 4. Quest Givers (NPCs + World Objects) & Required Code Support

### 4.1 Giver Breakdown (Fixing the "39-Quest Haru Vending Machine" Problem)

| Giver Category | IDs | Role in Chapter 1 | Why It Works |
| --- | --- | --- | --- |
| **Old Haru (NPC)** | `npc_old_haru` | Hub story anchors (`S1`, `S2`, `S4`, `S5`, `S6`, `S11`) and personal/ferry side quests (`a1_02`, `a1_04`, `a1_05`, `a1_08`, `a2_03`, `a2_05`, `a2_08`, `a3_05`) — **14** quests instead of 39. | Keeps Haru sharp and characterful without turning him into an omniscient spoiler machine for distant shrines and puzzles. |
| **Shiori (NPC / Companion)** | `npc_shrine_maiden` | Appears inside `Tide Cave` (`quest_story_05`), hands over the **Shield** at `Tide Cave Shrine`, heals/cleanses through Boss 1. *(If OD-6 = A: appears silently at restored Area 2/3 shrines for 1–2 lines on each Leaf.)* | Zero new 3D models needed; gives Shiori clear narrative continuity. |
| **Hub Notice Board (World Object)** | `obj_hub_notice_board` | Wooden toll/ferry board on Haru's pier holding routine island checks (`a1_01`, `a2_01`, `a3_01`). | Cleans up Haru's dialogue menu and fits his bureaucratic clerk personality. |
| **Shrines (World Objects)** | `obj_shrine_hub`, `obj_shrine_area_1..3` | On-site story continuations (`S3`, `S7`, `S8`, `S9`, `S12`, `S13`) and summit shrine defense (`a3_02`, `a3_08`). | Eliminates tedious backtracking to Haru's pier between mid-area story steps. |
| **Environmental Landmarks (World Objects)** | `obj_a1_plinth_ring`, `obj_a1_fog_bells`, `obj_a1_boathouse_beams`, `obj_a2_terrace_gate`, `obj_a2_temple_seal`, `obj_a2_roadside_jizo`, `obj_a2_mirror_pool`, `obj_a2_mill_wheel`, `obj_a2_bridge_plaque`, `obj_a3_torii_arch`, `obj_a3_chisel_wall`, `obj_a3_sanctum_gate`, `obj_a3_cliff_brazier`, `obj_a3_cracked_belfry`, `obj_a3_step_monument`, `obj_a3_ruined_loom` | Environmental puzzles and lore discoveries triggered when the player walks up and presses `F` (completing `auto` on site or turning in to Haru for lore reaction). | Preserves surprise on puzzles like *Three Bowls of Ash* and *Silent Ferry Bell* (zero Haru spoilers!). |

### 4.2 Exact Data & Code Support Needed

1. **`data/world.json` — Add `world_givers[]` alongside `npcs[]`:**
   ```json
   "world_givers": [
     { "id": "obj_hub_notice_board", "scene_id": "area_hub", "kind": "notice_board", "name": "Haru's Toll Board", "marker_id": "marker_hub_board" },
     { "id": "obj_shrine_area_1", "scene_id": "area_1", "kind": "shrine", "shrine_id": "shrine_area_1", "name": "Pine Shore Shrine", "marker_id": "marker_a1_shore_shrine" },
     { "id": "obj_a1_plinth_ring", "scene_id": "area_1", "kind": "landmark", "name": "Turned Stone Plinths", "marker_id": "marker_a1_plinth_ring" }
   ]
   ```
2. **`data/quests.json` — Generalize giver, turn-in, and unlock flags:**
   - Replace `giver_npc_id` with:
     - `giver_type`: `"npc" | "world_object"`
     - `giver_id`: FK → `world.npcs[].id` (if `"npc"`) or `world.world_givers[].id` (if `"world_object"`)
     - `turnin_type`: `"npc" | "world_object" | "auto"` *(optional; defaults to `giver_type`)*
     - `turnin_id`: FK or `null` when `turnin_type == "auto"` *(auto-pays EXP/coins/items on final step completion, e.g., opening a puzzle cache)*
     - `unlock_flags`: `array<string>` *(for shrines and areas only, e.g. `["shrine_area_1_restored"]` on `quest_story_02`; weapons are items, not flags, `D91`)*
     - `step.on_complete_flags` & `step.on_complete_items`: the sword and shield are granted here through `Game.grant_item`, so **`quest_story_05` gives the Shield at the `Tide Cave Shrine` step *before* the player fights `Bell Warden`**.
3. **`tools/validate_data.py`:**
   - Validate `(giver_type, giver_id)` and `(turnin_type, turnin_id)` against `world.npcs` / `world.world_givers` (or `"auto"`).
   - Verify `unlock_flags` belong to a small known enum (`shrine_*_restored`, `area_2_open`, `area_3_open`, `chapter_1_complete`).
4. **Godot Runtime Support (Small, Reusable):**
   - **`scripts/world/quest_interactable.gd`:** A lightweight `Area3D` script attached to NPCs, shrines, notice boards, and puzzle props with `@export var giver_id: String`. Listens to `F` interact when the hero is in range, displays a small overhead `!` (offer) or `?` (turn-in) marker queried from `QuestManager`, and launches `DialogueBox` (using `speaker_portrait = null` + object title for plaques/boards, or the hero's portrait for self-reflection lines).
   - **`scripts/core/quest_manager.gd` (Autoload):** Tracks `active_quests`, `completed_quests`, `step_progress`, and `unlock_flags` (serialized cleanly into `SaveManager` JSON!). Emits `flag_unlocked(flag_name)` so `Hero`, `CharacterVisual`, `HUD`, `ShopUI`, and `LootSystem` react automatically:
     - Weapons need no flag: the hero already follows the equipped items (`D91`, `scripts/core/equipment.gd`). The quest step calls `Game.grant_item`.
     - The shop, loot tables, `Crescent` and `Shield Counter` read what the hero owns or has equipped (`D64`, `D66`, `D83`).
     - The **`D81` combat arena** has its own gear, both equipped, so story progress never changes it.

---

## 5. Naming Clashes to Fix (Display Names Only — Stable JSON IDs Stay Unchanged)

| Current Name | Where Used | Why It Clashes | Proposed New Display Name |
| --- | --- | --- | --- |
| **Knight / Human faction** | Design doc; dialogue speaker tags | Western MMO boilerplate; contradicts an orphan who starts bare-handed (`D82`). | **The Ward**, still player-named. **Decided (`D95`)**, and the "turns out to be Japan" twist is dropped (`D94`). The other renames below are OD-7, still open. |
| **Lantern Abbot** | `D27`, `D29`, Boss 2 (`boss_dungeon_2`) | Christian/European monastic title next to torii, *miko*, and *shimenawa*. | **Lantern Priest** *(alt: **Lantern Bōzu**)* |
| **Aggro Call** | `skills.json` (`skill_aggro_call`) | Raw MMO tank jargon breaking folklore immersion. | **Bell Call** *(alt: **Shrine Call**)* |
| **Checkpoint Scroll** | `items.json` (`item_scroll_checkpoint`), `D64` | Raw game-system UI label ("Checkpoint"). | **Return Ofuda** *(alt: **Shrine Slip**)* |
| **Driftwood Helmet / Chest / Boots** | `D62`, `items.json` (`item_t1_*`) | Wearing driftwood armour sounds like a survival-game gag. | Tier 1: **Sedge Hat / Patched Haori / Straw Sandals / Driftwood Ring / Shrine Short-Blade / Lacquered Buckler** *(keep `item_t1_*` IDs)* |
| **Cedar / Shrine-Iron Helmet, Chest, Boots** | `D62`, `items.json` (`item_t2_*`, `item_t3_*`) | Generic medieval armour slot nouns ("Helmet / Chest"). | Tier 2: **Cedar Mask / Lacquered Haori / Cedar Tabi**; Tier 3: **Shrine-Iron Kabuto / Shrine-Iron Coat / Shrine-Iron Greaves** |
| **Small / Medium / Large HP Potion** *(optional)* | `items.json` (`item_potion_*`) | Functional, but slightly generic next to Kintsugi and *miko*. | **Leaf Tea (+10 HP) / Herb Tonic (+25 HP) / Shrine Elixir (+50 HP)** *(with clear `+HP` subtitle)* |
| **Haru's "toll lantern" (Story 1)** | `area1_quests.md` Story 1 | Area 1 had 6 separate lantern/bell quests; repetitive. | **Haru's cedar ferry stamp** *(cuts lantern overload)* |
| **Dialogue modernisms** | `area1_quests.md` (`S2`, `S3`, `a1_01`) | *"since Tuesday"*, *"municipal property"*, *"outlasted the apocalypse"* jar against timeless dusk-island prose. | *"since the last new moon"*, *"harbour property"*, *"outlasted the ferry"* |

---

## 6. Open Decisions (2 Options Each + Recommendation)

| ID | Decision Needed | Option A | Option B | Recommendation |
| --- | --- | --- | --- | --- |
| **OD-1** | **Sword unlock quest slot** | Merge discovering and restoring `Pine Shore Shrine` into **`quest_story_02`** (~22 min in). | Keep `quest_story_03`. | **Decided: A** (`D100`, replaces the quest number in `D82`). |
| **OD-2** | **Chapter 1 emotional payoff on the Aunt (`D16` boundary)** | Reveal **who she was** (a former shrine keeper whose scarf weave matches the shrine script and who helped erase history), while keeping **who killed her and why** strictly secret for late game (`D16` intact). | Reveal nothing at all about her past in Chapter 1 (strictest reading of current docs). | **Option A** — solves the weak Chapter 1 motivation without spoiling the late-game murder mystery. |
| **OD-3** | **Replacement rewards for `quest_side_a1_06` & `quest_side_a1_08` (open under `D67`/`D88`)** | Grant useful consumable bundles (`a1_06`: `2 × Return Ofuda + 1 × Medium Potion`; `a1_08`: `item_fashion_cape_pine + 1 × Large Potion + 2 × Medium Potion`) using existing item IDs. | Add new item types (e.g., *Shrine Incense* temporary buff or *Scarf Dye* cosmetic) as rewards for Side 6 & 8. | **Option A** — zero extra item systems needed for vertical slice; keeps Haru's Tier 1 Helmet & Chest valuable. |
| **OD-4** | **`Bell Call` (ex-`Aggro Call`) new unlock level & solo utility (`D86`)** | Move to **Level 7** (filling the dead L7 skill gap) and add a solo combat benefit: pulls enemies in 10 m **and** refills 50% Guard Meter (or interrupts caster wind-ups). | Move to **Level 8** as a pure 10 m pull (no combat bonus), leaving L7 for Tier 3 gear only. | **Option A** — ensures every area feels exciting in single-player while staying 100% MMO-ready as a tank taunt later. |
| **OD-5** | **World-object quest givers (`world_givers[]` + `"auto"` turn-in)** | Extend `world.json` & `quests.json` with `world_givers[]` (shrines, notice board, puzzle props) so Haru gives 14 hub quests instead of 39 and puzzles aren't spoiled. | Keep strict NPC-only `giver_npc_id` (`npc_old_haru`, `npc_shrine_maiden`, + 1 new Area 2 NPC) and skip schema changes. | **Option A** — small schema change (~30 lines in loader/validator), huge win for exploration and pacing. |
| **OD-6** | **Shiori's presence after `Tide Cave`** | Keep Dungeons 2–3 **solo** for combat (`docs/Hakuyo-game-design.md`), but let Shiori appear peacefully at restored Area 2 & 3 shrines to comment on each new Leaf (reuses `shrine_maiden.glb`, 0 credits). | Shiori rests permanently after `Bell Warden`; Area 2 & 3 rely solely on shrines, plaques, and Old Haru. | **Option A** — prevents Shiori from vanishing without explanation and adds emotional continuity for zero asset cost. |
| **OD-7** | **Naming clash cleanup scope** | Apply the full §5 display-name pass (*The Ward*, *Lantern Priest*, *Bell Call*, *Return Ofuda*, Japanese Tier 1–3 armour names; drop "Human faction" / "turns out to be Japan") while keeping all JSON IDs stable. | Rename only the 3 loudest clashes (*Lantern Abbot*, *Aggro Call*, *Checkpoint Scroll*) and keep *Knight* & *Driftwood*. | **Option A** — zero code risk (display strings only) and eliminates the East/West MMO identity split in one pass. |
| **OD-8** | **`status_burn` source in `Tide Cave` (Shiori's paid `cast_cleanse` clip)** | Add `status_burn` (`3%` max HP/s for `4 s`) to `Bell Warden`'s `red_slam` and `Tide Cave` Cultist Caster bolts. | Defer `status_burn` to Area 2/3, leaving Shiori's `cast_cleanse` unused in Chapter 1. | **Option A** — gives the paid `cast_cleanse` animation a memorable payoff during Dungeon 1. |
| **OD-9** | **Side quest count in Areas 2 & 3 (`D30`)** | Keep all **24** side quests (`8 / 8 / 8`) as in §3, keeping `D86`'s `17,765` EXP and `4,620` coins. | Cut to **16** and scale side EXP and coins up (`D30`). | **Decided: A**, with 16 as the fallback (`D101`). |

---

## 7. Implementation Task List (For Coding Sessions)

Ordered so each task fits one focused coding session and one PR, once Lior settles the open ODs:

1. **Task Q1 — Update Phase 2 Balance & Data Tables (`levels.json`, `skills.json`, `items.json`, `monsters.json`, `bosses.json`, `loot.json`, `balance_model.py`, `validate_data.py`):**
   - Apply `D86` (kills `2/4/6`, death penalty `5%`, D2 `1,300` / D3 `1,550`, L7 weapon hit `7–13`, `Ground Slam` L6, `Bell Call` per OD-4), `D87` (tier-capped Kintsugi mends `1/2/3`, slot-restricted weapon/shield affixes), `D89`/`D90` (Guard Meter + Defense), `D33` unarmed multipliers (`0.7×/0.85×/1.7×`), optional `status_burn` on Boss 1 / Tide Cave casters (OD-8), and approved display renames (OD-7). Re-run `balance_model.py` and `validate_data.py`.
2. **Task Q2 — Schema Support for World-Object Givers & Unlock Flags (`world.json`, `quests.json`, `dialogue.json`, `validate_data.py`):**
   - Add `world_givers[]` to `world.json`, add `giver_type`/`giver_id`/`turnin_type`/`turnin_id`/`unlock_flags` + step-level `on_complete_flags`/`on_complete_items` to `quests.json`, and author Area 1's 5 story + 8 side quest entries (`quest_story_01..05`, `quest_side_a1_01..08`) with full dialogue trees (beach-wreck opening, aunt's note, Haru fine/ledger, sword at `Pine Shore Shrine`, shield from Shiori at `Tide Cave Shrine`, wave gating).
3. **Task Q3: what is left after PR #24 (`scripts/core/equipment.gd`, `game.gd`, autotests):**
   - The hidden sword and buckler, the unarmed combo, the shield-only block and the arena override are built (`D91`, `D103`). Left: quest steps call `Game.grant_item`; `Crescent` and `Shield Counter` are gated on the items (`D83`) when skills exist.
4. **Task Q4 — `QuestManager` Autoload, `QuestInteractable`, & Save Integration (`scripts/core/quest_manager.gd`, `scripts/world/quest_interactable.gd`, `scripts/core/save_manager.gd`):**
   - Implement quest state machine (offer, wave prereqs, step tracking for `kill`/`deliver`/`explore`/`puzzle`/`talk`/`clear_dungeon`, step-level item/flag grants, `"auto"` turn-in, EXP/coin/item payouts), reusable `QuestInteractable` `Area3D` (`F` prompt + `!`/`?` icons for NPCs, shrines, boards, and landmarks), shop/loot filtering by owned weapons and shields (`D64`, `D66`), and `SaveManager` persistence.
5. **Task Q5 — Quest UI, Dialogue Box & Minimap Marker (`scripts/ui/dialogue_box.gd`, `scripts/ui/quest_log.gd`, `scripts/ui/minimap.gd`):**
   - Build portrait-capable `DialogueBox` (supports both NPC portraits and portrait-less world-object / hero-reflection captions), compact Quest Log (Story + Side tabs with current goal & rewards), and single active quest marker on the minimap (`D72`).
6. **Task Q6 — Author Area 2 & Area 3 Quest & Dialogue JSON (`data/quests.json`, `data/dialogue.json`, `data/world.json`):**
   - Populate `quest_story_06..15`, `quest_side_a2_01..08`, `quest_side_a3_01..08`, `item_leaf_02`/`03`, and Area 2–3 `world_givers[]` during Phase 6, verified by `validate_data.py` against exact `D86` (`17,765` EXP) and `D65` (`4,620` coins) totals.
