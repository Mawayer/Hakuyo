# Area 1 Plan v2 — Haru's Landing, Pine Shore & Tide Cave

> **Status: DRAFT – waiting for Lior's approval**
>
> Reconciles the old Area 1 plan (`Deliverables/content/area1_quests.md`) against Lior's weapon progression (**1. Fists only at start → 2. Earn the sword later → 3. Earn the shield after that**), `D1–D13` (`main`), `D14–D81` (PR #12, unmerged; `D14–D80` are Claude recommendations Lior can overrule, `D81` is Lior's decision), `08_combat_gap_audit.md` (PR #11), and the real 3D/2D assets built on `main` and PR #13 (`Hakuyo-wt/meshy-assets/`, perf hold just lifted by PR #14 `chore/perf-budget` — all models within caps and Low holds 60 FPS; still unmerged and unwired). **All of Area 1 (`Haru's Landing`, `Pine Shore`, and `Tide Cave`) is built around fists only (no sword, no shield).** Nothing in `Deliverables/`, `data/`, or game code was edited to produce this draft.

---

## 1. Diff Against Old Area 1 Plan (`Deliverables/content/area1_quests.md`)

| Old Plan Item (`area1_quests.md`) | Status | Why (Decision or Asset Citation) |
| --- | --- | --- |
| Hero starting weapons (sword + buckler from Level 1; `D33` unarmed dev-only) | **Changed (major)** | **Lior's weapon progression (Dec 13):** Hero starts with **fists only** (`punch1..3`, `idle_unarmed` in `hero.glb`; sword and buckler hidden, RMB block locked). Sword is earned later, shield after that. Reverses `D33`'s dev-only status for unarmed combat. |
| Block tutorials in `quest_story_01` ("Keep your buckler up"), `quest_story_03` (block bolts), & `quest_story_05` (Shiori "your iron will hold it … Do not meet red with a shield") | **Changed** | **Lior's weapon progression (Dec 13):** Knight has no sword or shield in Area 1 / `Tide Cave`. Area 1 teaches **3-hit fist combo + dodge roll (`Space`) + spacing**; Shiori's `D24` warning keeps the violet/red lore without assuming he holds iron/shield yet. |
| `quest_side_a1_08` reward (`Driftwood Buckler` `item_t1_shield_buckler`, `D67`) & Area 1 shop/loot sword & shield (`D5`, `D62`, `D66`) | **Changed / Remove from Area 1** | **Lior's weapon progression (Dec 13):** Giving a shield in `quest_side_a1_08` or selling/dropping Tier 1 sword & buckler in Area 1 breaks fists-only Area 1. Replace `quest_side_a1_08`'s buckler with **`Driftwood Chest` (`item_t1_chest`, Verdant)** and gate sword/shield gear, L4 `Shield Counter`, and Kintsugi `affix_block_refill` until earned. |
| Scene & shrine names (`Hub Shrine`, `Area 1: Shore and Forest Edge`, `Dungeon 1: First Cave`, `Shore Shrine`, `First Cave Shrine`, `Area 2`) | **Changed** | `D28` (PR #12): Hub = **`Haru's Landing`**, Area 1 = **`Pine Shore`**, Dungeon 1 = **`Tide Cave`**, Area 2 = **`Mist Terraces`**; shrines = **`<scene> Shrine`** (`Haru's Landing Shrine`, `Pine Shore Shrine`, `Tide Cave Shrine`). Stable IDs (`area_hub`, `area_1`, `dungeon_1`, `shrine_*`) stay unchanged (`D8`). |
| Combat testing location & respawn delay (`60 s` global) | **Changed** | `D81` (`Decided (Lior, Dec 13)`): the combat arena (`scenes/main.tscn`) stays permanently in the game for all combat tests (`3 s` arena respawn, pack testing, debug Shiori spawn, **and full Sword+Shield+Fists testing at any time**). World scenes (`Pine Shore`, `Tide Cave`) use `60 s` pack respawn (`D52`). |
| Opening beat (`quest_story_01` starts directly at Haru's desk) | **Changed** | `D15` (PR #12) + fists-only start: the aunt arranged passage long ago and left a note; **the boat broke up near shore and the Knight woke on the beach empty-handed**. Added a 10–15 m beach-wreck walk-in on the south shore of `Haru's Landing` leading onto Haru's pier. |
| 5 Story + 8 Side quest count, 156 min pacing, EXP totals (`1,830` story + `1,335` side + `975` clear + `180` kills = `4,320`, L5 `+160`) | **Still true** | Locked by `D3`, `D4`, `D30`, `D32`. Survives 1 worst-case L4 death (`-131` EXP). |
| Coin split (`154` story `[31,31,31,31,30]` + `160` side `8×20` = `314` quest; `650` Area 1 total; `"coins"` currency) | **Still true** | Upgraded from `Proposal (Q15)` to `D65` (`D7` for single currency `"coins"`). |
| Old Haru as sole Hub NPC, quest giver, and merchant | **Still true** *(model details updated)* | Confirmed by `D26` (sole Ch. 1 merchant at Hub; shrines still sell Checkpoint Scrolls). Real `old_haru.glb` (`8k` tris, `1.08 m`, PR #13) carries the **ledger on a hip cord** (not under arm) and has 4 clips (`idle`, `idle_doze`, `talk_gesture`, `talk_hip`) + 2 portraits (`dry`, `quiet`). |
| Story hooks & sample dialogue (permit fine, scarf-weave glyph, ledger margin in aunt's handwriting, unfinished ferry log, Shiori's violet/red line) | **Still true** *(upgraded from Proposal)* | Adopted as working Ch. 1 script/canon by `D16`, `D17`, `D21`, `D22`, `D24`, `D25` (PR #12). Aunt's death stays completely hidden in Ch. 1 (`D16`). |
| Shrine restoration & Area 2 gate (`quest_story_03` vs. `quest_story_05`) | **Changed (clarified)** | Resolves `docs/Hakuyo-game-design.md:112` vs. `shrines.json`: restoring `Pine Shore Shrine` (`shrine_area_1`) pushes back mist along the Pine Shore road to `Tide Cave`; **clearing `Tide Cave`** (`Bell Warden` + `item_leaf_01` + `Tide Cave Shrine`) opens Area 2 (`Mist Terraces`). |
| Shrine Maiden Spirit ("Name Open"; `asset_briefs.md` had a `gohei` wand; `D79` said 3 clips) | **Changed** | Named **`Shiori`** (`D23`). Real `shrine_maiden.glb` (`9k` tris, `1.11 m`, PR #13) is **bare-handed** (wand v1 rejected for A-pose), has **4 clips** (`idle_float`, `glide_follow`, `cast_heal`, `cast_cleanse`) + `portrait_maiden.png`, and appears upon entering `Tide Cave`. |
| Shiori's Burn cleanse (`cast_cleanse`) in `Tide Cave` | **Changed (gap flagged)** | `companions.json` & real `cast_cleanse` clip cleanse `status_burn`, but zero enemies currently apply `status_burn` in `monsters.json`/`bosses.json`. Draft proposes adding Burn to `Bell Warden`'s `red_slam` and/or `Tide Cave` casters (see §3 Question 1). |
| Dungeon 1 Boss ("Name Open"; brief only) | **Changed** | Named **`Bell Warden`** (`D29`, look `D13` Tall Bell-Cloak Warden, shared 24-bone rig family `D12`). Real `boss_dungeon_1.glb` (`11k` tris, `1.93 m`, PR #13) has 8 clips (`idle`, `walk`, `run`, `swipe_attack`, `swipe_alt`, `red_slam`, `hurt`, `death`); timings `D53`/`D54` (`0.8 s` swipe, `1.2 s / 3.5 m` red slam). Note: cloak & `shimenawa` ropes only, no physical hanging bell. |
| Tier A enemies (`melee`, `caster`, `summoner`, `minion`) | **Changed (assets & stats updated)** | Real models exist: `monster.glb` (in-game), `cultist_caster.glb` + `cultist_staff.glb` (`1,478` tris), `cultist_summoner.glb` + `cultist_censer.glb` (`1,411` tris) on PR #13 (differs from `D77` which assumed Blender props & 2 clips). Melee `attack_range_m` = `1.2 m` (`D39`); caster/summoner/minion stats `D50`; pack tokens & `60 s` respawn `D52`; minion named **`Bound Shade`** (`D29`, `0.65×` translucent violet `monster.glb`); Elites stay disabled (`D58`). |
| Gear, bag & fashion rewards (`item_t1_*` placeholders; fashion cape `TBD`) | **Changed** | `D62` names Tier 1 gear **`Driftwood`** and bags `Ferry Satchel`, `Cedar Pack`, `Keeper's Trunk`. Under fists-only Area 1, active Area 1 slots are the **4 armour/ring slots** (`helmet`, `chest`, `boots`, `ring_1` — quests reward Verdant `Driftwood Ring`, `Boots`, `Helmet`, and `Chest` instead of Buckler). `D59`/`D60` lock **`item_fashion_cape_pine`** on `quest_side_a1_08`. |
| `item_leaf_01` as first & only readable Leaf (`quest_story_05`) | **Still true** | Locked by `D8`, `D19`, `D20`, `D22`. All earlier stones/beams are unreadable or non-Leaf tally notches. |
| `quest_side_a1_05` Kintsugi intro (`3 × item_potion_small`, no free mend) & `quest_side_a1_02` (no fake discount) | **Still true** | Locked by `D6` (paid Kintsugi only: `25% / 50% / 100%` of buy price) and Wave 2 review fix Q5. |
| Non-NPC world-object quest givers (`Shrine plaque`, `Driftwood mooring post`) | **Remove** | Kept removed from Wave 2 fix Q5; all 13 Area 1 quests use `npc_old_haru` (plus `npc_shrine_maiden` / Shiori inside `Tide Cave`) so every giver resolves in `world.json`. |

---

## 2. Updated Area 1 Plan (Draft)

### 2.1 World Structure & Map Layout (3 Story Scenes + Separate Permanent Arena)

- **Permanent Combat Test Arena (`scenes/main.tscn` — outside story progression, `Decided (Lior, Dec 13, D81)`):** Stays in the game forever for all combat feel, pack, boss, and healer tests (`3 s` monster respawn, debug spawn for packs/Shiori, Movement Lab `F1`). Never part of the Area 1 quest path.
- **Camera & Look:** Fixed orthographic camera (`-30°` pitch, `45°` yaw, `9.4 m` view height, `D1`); permanent dusk sky (`backdrop_dusk.png`), warm shrine/lantern light pools, dark mossy slate (`floor_dusk.png`) on shrines/pier/cave, low-noise shore and pine floors in `Pine Shore`. Move speed (`3.0` vs. `4.2 m/s`) is settled in Phase 5 on these real maps (`D1`).

```
[Scene 1: area_hub — Haru's Landing (Enemy-Free, L1)]
  South Beach Wreck (D15 spawn: broken boat timber, awake on sand)
        |  (~12 m walk north onto pier)
  Haru's Pier & Ledger Desk (npc_old_haru: quests, shop, junk, bags)
  Haru's Landing Shrine (shrine_hub: starts_restored, safe_radius 12 m [D75],
                         Kintsugi hearth, Checkpoint Scrolls, autosave/respawn)
        |  (North pier gate — cleared in quest_story_01)
        v
[Scene 2: area_1 — Pine Shore (Combat Zone, Tier A, L1 -> L4)]
  1. Broken North Pier & Tide Pools (melee packs of 3; story 01, side 01, side 02 ferry shack)
  2. Driftwood Shore & Dark Torii (melee packs of 3-4; story 02, side 07 boathouse tally beams)
  3. Pine Shore Shrine (shrine_area_1: safe_radius 10 m [D75], restored in story 03;
                        surrounded by 3 lantern plinths for side 03; mist clears north!)
  4. Forest Edge & Bell Grove (melee + Cultist Caster packs of 4; story 03, side 04 pine circle,
                               side 05 watchtower tea cup, side 06 coastal fog bells)
  5. Sunken Stone Bridge & Pine Ridge (Cultist Summoner + Bound Shades + escort packs of 4-6;
                                       story 04 sealed torii lintel, side 08 bridge clear)
        |  (East ridge gate — unlocked ONLY after clearing Tide Cave) --> [Area 2: Mist Terraces]
        |  (Cave mouth torii — opened in quest_story_04)
        v
[Scene 3: dungeon_1 — Tide Cave (Dungeon, Tier A + Bell Warden, Rec L4 -> L5)]
  1. Cave Entrance (Shiori appears on entry [doc], binds to follow & heal the Knight)
  2. Tide Cave Shrine (shrine_dungeon_1: safe_radius 8 m [D75], checkpoint + Kintsugi + scrolls)
  3. Tidal Chambers (3-4 Tier A packs mixing melee, caster+staff, summoner+censer+Bound Shades;
                     1-2 dungeon chests [D66: guaranteed 1 gear + 50% large potion])
  4. Boss Hall (Bell Warden [boss_dungeon_1]: violet swipes + red 3.5 m slam;
                clear altar holds item_leaf_01 -> unlocks Mist Terraces)
```

### 2.2 Characters & Enemies Roster (Strictly Existing Models Only)

Every character and enemy in Area 1 uses a model that already exists on `main` or PR #13 (`Hakuyo-wt/meshy-assets/`, all within PR #14 `docs/PERF_BUDGET.md` caps; pending Lior's merge & `config/assets.cfg` wiring):

| Entity (ID) | Display Name | Model & Props | Asset Status | Role & Clips Used in Area 1 |
| --- | --- | --- | --- | --- |
| **Player (`hero_player`)** | Player-chosen ("The Knight") | `hero.glb` (`12k` tris, `1.18 m`, **sword & buckler hidden in Area 1**); `portrait_knight_calm/guarded.png` *(head/scarf only — no sword/shield shown)* | **Built in `main`** *(portraits on PR #13)* | **Fists only in Area 1:** 3-hit unarmed combo (`punch1..3` — `punch3` already `170.6°` wide! — scaled `1×/1.2×/2.4×` off L1–L5 weapon hit), `idle_unarmed`, `1.5 m` full-i-frame dodge roll (`Space`, `D1`), skills usable bare-handed (`Crescent` air-wave L1, `Dash` L2, `Whirlwind` spin L3; `Shield Counter` deferred until Shield unlock). *(Sword & buckler stay testable anytime in the `D81` arena.)* |
| **NPC (`npc_old_haru`)** | **Old Haru** | `old_haru.glb` (`8k` tris, `1.08 m`, hip-cord ledger); `portrait_haru_dry/quiet.png` | **PR #13 (perf passed, unmerged)** | Hub quest giver & sole Ch. 1 merchant (`D26`). Clips: `idle`, `idle_doze`, `talk_gesture`, `talk_hip`. |
| **Companion (`comp_shrine_maiden` / `npc_shrine_maiden`)** | **Shiori** (`D23`) | `shrine_maiden.glb` (`9k` tris, `1.11 m`, bare-handed); `portrait_maiden.png` | **PR #13 (perf passed, unmerged)** | Immortal, untargetable `Tide Cave` healer (`12%` HP / `3 s` below `70%`, `40%` / `20 s` cd, cleanses `status_burn`). Clips: `idle_float`, `glide_follow`, `cast_heal`, `cast_cleanse`. |
| **Melee (`mon_cultist_melee_a`)** | **Hooded Cultist** | `monster.glb` (`8k` tris, `1.14 m`, crimson trim) | **Built in `main`** | L2 Tier A (`25–35` HP, `3–5` dmg, `1.2 m` attack range `D39`, `1` EXP, `2` coins 60%). |
| **Caster (`mon_cultist_caster_a`)** | **Cultist Caster** | `cultist_caster.glb` (`8k` tris, violet trim) + `cultist_staff.glb` (`1,478` tris) | **PR #13 (perf passed, unmerged)** | L2 Tier A (`20–28` HP, `2–4` dmg violet bolt, `7 m` range, `8 m/s`, `0.9 s` wind-up, `2.5 s` cd, `D50`). Clips: `idle/walk/run/hurt/death` + `cast_bolt` (`cast_alt` spare). |
| **Summoner (`mon_cultist_summoner_a`)** | **Cultist Summoner** | `cultist_summoner.glb` (`8k` tris, ash/bone-gold trim) + `cultist_censer.glb` (`1,411` tris) | **PR #13 (perf passed, unmerged)** | L2 Tier A (`25–35` HP, `3–5` melee, `8 s` summon cd, max `2` alive / `4` per life, `D50`). Clips: `idle/walk/run/attack/hurt/death` + `summon_rite`. |
| **Minion (`mon_cultist_minion_a`)** | **Bound Shade** (`D29`) | `0.65×` scaled translucent violet-tinted `monster.glb` (`0` credits, shader variant) | **Built base (`main`); shader pending Phase 3** | L2 Tier A (`10–14` HP, `2–3` dmg, `0` EXP, `0` coins, no drops, `D50`). |
| **Boss 1 (`boss_dungeon_1`)** | **Bell Warden** (`D29`) | `boss_dungeon_1.glb` (`11k` tris, `1.93 m`, 24-bone Meshy rig `D12`, Tall Bell-Cloak Warden `D13`) | **PR #13 (perf passed, unmerged)** | End of `Tide Cave` (Rec L4, `1,800` HP, `8–12` violet swipe `0.8 s` wind-up / `0.9 s` recovery, `22` red slam `3.5 m` radius / `1.2 s` wind-up / `10 s` cd, `D53`/`D54`). Clips: `idle`, `walk`, `run`, `swipe_attack`, `swipe_alt`, `red_slam`, `hurt`, `death`. |

*(Elites `mon_cultist_elite_a` stay disabled per `D58` until must-haves ship.)*

### 2.3 Quests — Fists-Only Area 1 (5 Story Steps + 8 Side Requests — 156 min, 4,320 EXP, 650 Coins)

- **Area 1 Combat & Economy Rule (Fists Only):** Through all of `Haru's Landing`, `Pine Shore`, and `Tide Cave`, the Knight fights **bare-handed** (`punch1..3`, `1×/1.2×/2.4×` base weapon-hit scaling) and defends with the **`1.5 m` dodge roll (`Space`)** and positioning (RMB block & block gauge stay locked until the Shield is earned). Old Haru's Area 1 shop stocks potions, `Driftwood` armour/ring (`helmet`, `chest`, `boots`, `ring_1` — `25` coins each), and bags (`Ferry Satchel`, etc.), **no swords or shields yet**; Area 1 & `Tide Cave` loot tables drop only those 4 slots + potions/junk; Kintsugi skips `affix_block_refill` until the Shield unlocks.

#### Story Steps (`Haru's Landing` → `Pine Shore` → `Tide Cave`)

| ID | Title | Giver | Scene / Landmarks | EXP (`D3`) | Coins (`D65`) | Rewards & Story Beat |
| --- | --- | --- | --- | ---: | ---: | --- |
| `quest_story_01` | **Unpermitted Arrival** | `npc_old_haru` | `Haru's Landing` (south beach wreck → pier) → `Pine Shore` north pier (`marker_a1_pier_gate`) | `345` | `31` | `2 × item_potion_small`. Knight wakes empty-handed by his broken boat (`D15`), walks onto Haru's pier, gets hit with Haru's 40-coin landing fine (*"No ticket, no sword, no shield—keep your feet moving and roll through the violet swings"*), and clears 3 melee cultists with bare fists to retrieve Haru's toll lantern (`D25`). Teaches **3-hit fist combo (`punch1..3`) & dodge roll (`Space`)**. |
| `quest_story_02` | **The Dark Torii** | `npc_old_haru` | `Pine Shore` driftwood shore (`marker_a1_shore_shrine`) | `355` | `31` | `1 × item_potion_small`. Follows dusk cultist circuit (`D22`) to darkened `Pine Shore Shrine`, lights 2 toppled stone lanterns, inspects unreadable floorboard slate whose curves echo the aunt's scarf weave (`D22`, `D25`; zero text decoded). Teaches **pack spacing, roll pass-through, and wide `punch3` (`170.6°`) finisher**. |
| `quest_story_03` | **Restoring Pine Shore Shrine** | `npc_old_haru` | `Pine Shore` Bell Grove (`marker_a1_bell_grove`) → `shrine_area_1` | `365` | `31` | Restores `Pine Shore Shrine` (zero coin cost; clears mist along Pine Shore road toward `Tide Cave`) + `1 × item_scroll_checkpoint`. Defeats first `Cultist Caster` (with staff) to recover the shrine bell; teaches **dodging / closing distance (`Dash` skill) through violet caster bolts**. |
| `quest_story_04` | **The Ledger's Margin** | `npc_old_haru` | `Haru's Landing` → `Pine Shore` ridge & cave mouth (`marker_a1_cave_approach`) | `375` | `31` | `1 × Driftwood Ring` (`item_t1_ring`, Verdant, `D62`/`D67`). Haru flips his hip-cord ledger and finds the Knight's landing written years before his birth in the aunt's handwriting—Haru recognises it and deflects (`D17`, `D25`). Knight defeats the `Cultist Summoner` (with censer + `Bound Shades`) outside `Tide Cave` to open the cave gate. |
| `quest_story_05` | **Tide Cave, First Leaf** | `npc_old_haru` → `npc_shrine_maiden` (Shiori) | `Tide Cave` (`dungeon_1`, `marker_d1_boss_hall`) | `390` + `975` clear | `30` + `120` boss | **`item_leaf_01` (First Readable Leaf, `D8`)** + Boss guaranteed Amber+ armour/ring & Large Potion (`D66`) + *(recommended Sword unlock milestone — see §3 Question 1!)*. Shiori appears immediately upon entering `Tide Cave` (`D23`), binds to heal the bare-handed Knight, warns about violet vs. red (`D24` adapted for no shield yet), and backs him through `Tide Cave Shrine` and the `Bell Warden` fight. The unfinished autumn ferry log (`D22`, `D25`) turns the tone quiet and opens Area 2 (`Mist Terraces`). |

#### Side Requests (`Pine Shore`, All `npc_old_haru`, 8 min & 20 Coins Each, No Pre-D1 Readable Leaves, No Early Sword/Shield)

| ID | Title | Type | Landmark & Summary | EXP (`D3`) | Coins (`D65`) | Rewards (`D59`, `D60`, `D62`) |
| --- | --- | --- | --- | ---: | ---: | --- |
| `quest_side_a1_01` | **Salt-Stained Tax Tally** | `explore` | `marker_a1_tide_stones`: copy carved numeral notch marks (not a Leaf) on 3 tide-pool stones; Haru grumbles over "two coins / three coins" kelp tax (`D7`). | `155` | `20` | `2 × item_potion_small` |
| `quest_side_a1_02` | **Haru's Missing Abacus** | `deliver` | `marker_a1_ferry_shack`: recover Haru's cedar abacus from a melee cultist pack shaking it like a rattle. | `160` | `20` | `1 × item_junk_torn_ribbon` |
| `quest_side_a1_03` | **Three Bowls of Ash** | `puzzle` | `marker_a1_plinth_ring`: rotate 3 stone lantern plinths around `Pine Shore Shrine` toward dusk to reveal a hidden gear cache. | `160` | `20` | `1 × Driftwood Boots` (`item_t1_boots`, Verdant) |
| `quest_side_a1_04` | **Bowing at Nothing** | `explore` + `kill` | `marker_a1_pine_circle`: interrupt a Cultist Caster's dusk ritual (`D22`) and inspect the moss-buried torii foundation. | `165` | `20` | `1 × item_scroll_checkpoint` |
| `quest_side_a1_05` | **A Seam of Gold** | `deliver` | `marker_a1_watchtower` → `shrine_hub`: bring a cracked tea cup to `Haru's Landing Shrine` to learn **Kintsugi mending** (*"Works on worn armour and charms, too"* — paid in coins per `D6`, no free mend). | `170` | `20` | `3 × item_potion_small` |
| `quest_side_a1_06` | **Silent Ferry Bell** | `puzzle` + `kill` | `marker_a1_fog_bells`: ring 3 coastal fog bells low-to-high and defeat 2 cultists drawn from the mist. | `170` | `20` | `1 × Driftwood Helmet` (`item_t1_helmet`, Verdant) |
| `quest_side_a1_07` | **Margins of the Dock** | `explore` | `marker_a1_boathouse`: count shrinking boat-hull tally notches (`30 → 12 → 4 → 1 → blank beam`, non-Leaf) under the old boathouse beams; Haru goes quiet. | `175` | `20` | `2 × item_potion_small` |
| `quest_side_a1_08` | **Before the Gate Closes** | `kill` | `marker_a1_stone_bridge`: clear a Cultist Summoner + escort holding the stone bridge overlooking `Tide Cave`. | `180` | `20` | `1 × Driftwood Chest` (`item_t1_chest`, Verdant — **replaces early Buckler**) + **`item_fashion_cape_pine`** (`D59`, `D60`) |

- **Area 1 Totals Check:** `1,830` (story) + `1,335` (side) + `975` (`Tide Cave` clear) + `180` (~180 Tier A kills) = **`4,320` EXP** (reaches **Level 5** with `+160` margin, surviving 1 L4 death `-131`). Coins: `154` (story) + `160` (side) + `120` (`Bell Warden`) + `216` (kills) = **`650` coins**. Time: `55 + 64 + 22 + 15` = **`156` min** (`2.6 h`).

### 2.4 `Tide Cave` (`dungeon_1`) & `Bell Warden` Encounter Flow (Fists Only + Shiori)

1. **Entrance & Companion Bind:** Crossing into `Tide Cave` spawns **Shiori** (`shrine_maiden.glb`, bare-handed `idle_float` / `glide_follow`). She greets the bare-handed Knight (using `portrait_maiden.png`), delivers the adapted `D24` warning (*"Violet is their borrowed trick—it bends to iron, once you have steel to meet it; until then, keep moving. Red is older; never meet red head-on."*), and heals automatically throughout the cave (`12%` HP / `3 s` below `70%`, `40%` HP / `20 s` cd, cleanses `status_burn`).
2. **Mid-Cave Checkpoint:** **`Tide Cave Shrine`** (`shrine_dungeon_1`, `safe_radius_m: 8.0` per `D75`) lets players save, mend `Driftwood` armour/ring with Kintsugi, or buy Checkpoint Scrolls (`15` coins, `D64`) before the deeper chambers.
3. **Combat Chambers (`3–4` packs + `1–2` chests):** Mixes `Hooded Cultist`, `Cultist Caster` (with staff), and `Cultist Summoner` (with censer + `Bound Shades`) in packs of 3–6 under the 2-token attack rule (`D52`). Dungeon chests guarantee `1` Tier 1 `Driftwood` armour/ring piece + `50%` Large Potion (`D66`).
4. **Boss Hall (`Bell Warden`):** `1,800` HP, recommended L4 (`74` HP; bare-handed `punch1..3` + `Space` roll + Shiori heals). Alternates violet swipes (`swipe_attack` / `swipe_alt`, `8–12` dmg, `0.8 s` wind-up, `0.9 s` recovery — dodged bare-handed in Area 1, showing why a shield will feel awesome later!) with the `3.5 m` red ground slam (`red_slam`, `22` dmg, `1.2 s` wind-up, `10 s` cd; escaped via the `0.40 s` roll i-frames, `D1`/`D53`/`D54`). Defeating him drops `120` coins, guaranteed Amber/Crimson armour/ring (`75/25`) + Large Potion (`D66`), pays `975` EXP, reveals **`item_leaf_01`** carved under the boss altar (plus the recommended Sword milestone — see §3 Question 1), and unlocks the east ridge gate to **`Mist Terraces`** (`area_2`).

### 2.5 Assets Still Missing for Area 1 Vertical Slice (Phase 5)

*(No Meshy or Nano Banana credits spent here; every generation still requires Lior's approval in chat.)*

1. **Pending PR #13 Merge & Wiring:** PR #13 (`boss_dungeon_1.glb`, `cultist_caster.glb`, `cultist_summoner.glb`, `cultist_staff.glb`, `cultist_censer.glb`, `shrine_maiden.glb`, `old_haru.glb`, 5 portraits, `floor_dusk.png`, `backdrop_dusk.png`) passed PR #14 `chore/perf-budget` (hold lifted; all models within caps: `≤12k` hero/boss, `≤8k` cultists, `≤10k` NPC/companion, `≤2.5k` props; Low holds 60 FPS), but still awaits Lior's merge and wiring into `config/assets.cfg`.
2. **Shader Variants (0 Credits, Phase 3):** `Bound Shade` (`0.65×` translucent violet `monster.glb`), death violet-mote burst (`D41`), and Shiori bare-hand heal/cleanse VFX.
3. **2D Ground Textures (`Pine Shore` biomes):** Only mossy stone (`floor_dusk.png`) exists today. Still need **wet shore sand/pebble** and **pine-forest earth/needles** seamless floor textures (low-noise dusk palette).
4. **Low-Poly 3D Environment & Quest Props (Phase 5 kit — follow PR #14 `docs/PERF_BUDGET.md` prop cap `≤2.5k` tris, 1 mesh/material/512 texture, scene `<150` draw calls / `<150k` tris):**
   - Shrine altar + stone lantern (dark & warm-lit states)
   - Torii gate (shore dark torii & `Tide Cave` entrance)
   - Broken wooden boat wreck (for `D15` arrival) + wooden pier planks + ruined boathouse frame (with notched beams)
   - Stylized dusk Japanese pine trees, tide-pool rocks, sunken stone bridge railings, cave walls/arches, boss altar slab
   - Quest/loot props: dungeon loot chest (closed/open), coastal fog bell & offering bell, stone lantern plinths (`quest_side_a1_03`), boundary stones
5. **Wearable Hero Gear:** **`item_fashion_cape_pine`** (`quest_side_a1_08` reward, `D59`/`D60`) has no 3D cape mesh yet; Tier 2 `Cedar` sword & buckler (unlockable at L4 before `Tide Cave`) currently share the default `sword.glb` and `buckler.glb` unless tinted or modelled later.
6. **2D UI, Minimap & Audio:**
   - Icons for 6 active gear slots (`Driftwood`/`Cedar`), 5 rarities, potions, Checkpoint Scroll, `item_leaf_01`, `item_fashion_cape_pine`, 7 skills, and 3 statuses (`Slow`, `Stun`, `Burn`)
   - Top-down minimap renders (`D72`) for `Haru's Landing`, `Pine Shore`, and `Tide Cave`
   - 4 looping Japanese-instrument tracks (shamisen/taiko/flute + dark drones: Hub, `Pine Shore`, `Tide Cave`, `Bell Warden`) and real SFX replacing the 12 placeholder WAVs + new skill/shrine/cleanse/boss/blip SFX

---

## 3. Open Questions for Lior (With Recommendations)

| # | Question | Recommendation |
| --- | --- | --- |
| **1** | **Where in the story does the hero earn the Sword, and where the Shield?** *(Area 1 + `Tide Cave` are fists only.)* | **Sword at the end of `Tide Cave` (`quest_story_05`, L5)** — claimed from the boss altar alongside `item_leaf_01` (or gifted by Old Haru when returning to `Haru's Landing` for `Mist Terraces`), unlocking `sword.glb`, `sw_cut1..3` + `D2` wide sweep, and the `weapon` slot for Area 2 (`Mist Terraces`, L5–L7). **Shield at `Mist Terraces Shrine` (`quest_story_08`, L6 — mid-Area 2, right before solo `Sunken Temple`)**, unlocking `buckler.glb`, RMB block + block gauge (`D11`), `shield` slot, and `Shield Counter` right when Shiori is no longer there to heal you in Dungeon 2! *(Alt: Shield on clearing `Sunken Temple` at L7, giving 1 clean weapon tier per area: Area 1 Fists, Area 2 Sword, Area 3 Sword+Shield.)* |
| **2** | **Skills & unarmed feel during fists-only Area 1:** `skills.json` currently unlocks **`Shield Counter` at Level 4** (before the shield exists!) and names L1 `Crescent` a "slash wave". Also `punch1..3` currently have `0.45–0.47 m` reach and legacy fixed `10/12/24` damage (`G3`). How should skills and punches adapt? | Move **`Shield Counter`** to unlock automatically when the **Shield** is earned (L6, swapping cleanly with `Aggro Call` or unlocking as a shield milestone). Keep L1 `Crescent` (fist air-wave), L2 `Dash`, and L3 `Whirlwind` (unarmed spin) usable bare-handed in Area 1, and scale `punch1..3` off `1× / 1.2× / 2.4×` weapon hit (`G3`), play-testing punch reach (`0.47 m` + lunge) against Tier A packs in the `D81` arena. |
| **3** | **Burn source in `Tide Cave`:** Shiori's role (`companions.json`) cleanses `status_burn` and PR #13 paid for a dedicated `cast_cleanse` clip, but no Area 1 or `Tide Cave` enemy inflicts Burn yet. Which attack should apply `status_burn` (`3%` max HP/s for `4 s`)? | Apply `status_burn` on **`Bell Warden`'s `red_slam`** (punishes missed dodges and creates a clear hero moment when Shiori cleanses it) **and** on **`Tide Cave` Cultist Casters' bolts** (or Summoner censer) so players see Shiori cleanse at least once before the boss. |
| **4** | **PR #12 decisions (`D14–D80`) & asset/combat corrections:** Approve adopting `D14–D80` as the Area 1 baseline (including story `D14–D29`, names `Haru's Landing / Pine Shore / Tide Cave / Shiori / Bell Warden`, and `Driftwood` gear / `item_fashion_cape_pine`), while reversing `D33` (unarmed ships as Area 1!), updating `D67` (`quest_side_a1_08` Buckler → Chest), correcting `D77`/`D79`/`D80` to match real PR #13 assets, and fixing `D36` (`move_cancel`) to `0.40/0.40/0.54` per `G4`? | **Yes.** Reconcile `D33`, `D36`, `D67`, `D77`, `D79`, and `D80` on PR #12 so every decision matches weapon progression and real PR #13 assets, then merge and apply to `Deliverables/data_draft/` and the design doc. |
| **5** | **`Bell Warden` name vs. physical model:** `boss_dungeon_1.glb` has a bell-shaped cloak and `shimenawa` shrine ropes, with no literal hanging bell, right after quests about shrine/fog bells. Keep the name `Bell Warden` as-is? | **Keep `Bell Warden`** without regenerating the mesh ("Bell" reads cleanly off his bell-cloak silhouette and shrine-bell theme). Only add a tiny Blender rope-bell prop later if playtesters ask. |
| **6** | **Opening beach shipwreck beat (`D15`):** Place the broken boat & sand beach on the south edge of `Haru's Landing` (`area_hub`, a 10–15 m walk up onto Haru's pier), or skip the physical beach and start directly at Haru's desk? | **Include the south beach & broken boat inside `Haru's Landing`** (same scene, zero extra scene transition) so `D15` plays out visually in 5 seconds and naturally explains why the Knight arrives empty-handed before Haru's permit-fine joke lands. |
| **7** | **`item_fashion_cape_pine` visual mesh in Phase 5:** Build a ~500-tri hand-painted cape in Blender (0 Meshy credits) attached to the Knight's back socket for the Area 1 slice, or grant the item in data first and defer the 3D cape mesh to Phase 6/7? | **Build a lightweight ~500-tri Blender cape in Phase 5 (0 Meshy credits)** so Area 1's signature side-quest fashion reward (`quest_side_a1_08`) visibly shows on the Knight. |
| **8** | **Shrine restoration vs. Area 2 gate wording:** Confirm that restoring `Pine Shore Shrine` clears the mist road to `Tide Cave`, while **clearing `Tide Cave`** (`Bell Warden` + `item_leaf_01` + `Tide Cave Shrine`) opens Area 2 (`Mist Terraces`)—and update `docs/Hakuyo-game-design.md` L112 accordingly? | **Yes.** Keeps `Tide Cave` unskippable while every restored shrine remains a pure, visible reward. |
| **9** | **Max active enemies on screen (`PR #14` proposal: `12`):** `Pine Shore` & `Tide Cave` use packs of `3–6` (`D52`) plus up to `2` `Bound Shades` per summoner (`D50`). Should Area 1 pack spacing ensure no more than 2 packs (`≤12` enemies total) can ever aggro simultaneously, matching PR #14's `12`-enemy cap? | **Yes.** Space Area 1 and `Tide Cave` packs at least `16–18 m` apart (`> 2×` notice range) so normal play fights 1 pack (`3–6`) and even an aggressive pull stays `≤12` enemies on screen. |
