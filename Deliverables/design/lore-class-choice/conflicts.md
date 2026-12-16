# Conflicts, Proposals & D92–D102 Alignment Check

Everything the new class-choice & weapon-awakening story breaks or leaves open against `docs/Hakuyo-game-design.md`, `AntigravityInbox/04_decisions.md` (`D1–D103`), and active build/PRs. **Nothing below is decided here** — every conflict lists two or three options for Lior to choose. Where an option is marked **`Recommended (Proposal — not decided)`**, it is a proposal awaiting Lior's approval.

---

## Direct Answers to Two Open Questions

### 1. Is the ruined shrine the same place as Pine Shore Shrine?
**Recommended answer: Yes — make the ruined shrine *be* Pine Shore Shrine** (Area 1's shrine, `D28`, `D100`).
- Chapter 1 is scoped to exactly seven shrines (`D8`, `D28`), and `D100` already puts Quest 2's weapon milestone at Pine Shore Shrine.
- Before Quest 2, Pine Shore Shrine *is* dark, broken, and overrun by bowing cultists. Clearing it lets the Ward discover the two fallen warriors inside, choose Lancer or Swordsman, and relight the shrine — converting the ruin into Area 1's warm safe checkpoint, Kintsugi altar (`D75`), and hub-warming trigger (`D102`).
- *Alternative (a separate ruined roadside sanctuary before Pine Shore Shrine)* is included under **C1** below.

### 2. What happens to Shiori giving the shield and to the Tide Cave shield now that only the Lancer has one?
- **Shiori giving the shield (`D82`):** Retired as a generic hand-off, because the Swordsman never wears a shield and the Lancer already inherits the Fallen Knight's buckler in Quest 2 (unless Lior delays the buckler under **C4 Option 2**). Shiori stays essential in Tide Cave as the bound AI healer (`D23`), the emotional witness to her former fellow keeper the Bell Warden (`D97`), and the voice of the violet-vs-red magic rule (`D24`). Three options for her replacement gameplay beat at Tide Cave Shrine are in **C2**.
- **The Tide Cave shield item (`D82` / Tier 2 drop):** Replaced by the decided **story weapon awakening** (`D105`) — for the Lancer, the Fallen Knight's buckler awakens alongside the pike across Tide Cave (reaching full Tier 2 power when the Bell Warden falls); for the Swordsman, the twin shorter swords awaken instead. There is no awkward off-class shield left sitting in Tide Cave's loot table.

---

## Alignment Audit Against Existing Story Decisions (`D92–D102`)

| Decision | Canon Rule | Alignment with New Story | Needs a Choice? |
| --- | --- | --- | --- |
| **D92** | Cultists are forgotten islanders; a small named inner circle stole names and killed the aunt. | **Fits** (the two fallen warriors are a strong foil — they refused to give up their names and left echoes instead of hollow masks), **but** the new *"wakes after something happened to the world"* opening must reconcile with the aunt's murder. | **Yes → C8, C12** |
| **D93** | Chapter 1 gives **hints only** about the cultists; plain reveal waits for Chapter 2. | **Risk to guard:** returning ghosts inside Tide Cave and Areas 2–3 must *not* blurt out who the cultists really are. | **Yes → C12** |
| **D94** | Wider, fading world across the water; drop "turns out to be Japan". | **Aligns cleanly** with waking alone after something happened to the world. | No |
| **D95** | Hero is called **"The Ward"** (replaces "Knight"). | **Aligns & now essential:** keeping "The Ward" for the player prevents a direct naming clash with the Lancer's **Fallen Knight** ghost. (Clean up stray "Knight" mentions in `04_decisions.md` / old drafts.) | No (editorial cleanup in `changes.md`) |
| **D96** | Bosses' tall 1:5 proportions are deliberate horror ("the hunger stretched them"). | **Aligns cleanly** with the decided big Bell Warden waiting at the end of a long Tide Cave. | No |
| **D97** | Bell Warden was Tide Cave's keeper beside Shiori; she says one line after the fight. | **Minor tension:** the class ghost also returns at Tide Cave's climax to fully awaken the weapon — ensure the ghost does not step on Shiori's post-boss line. | **Yes → C12** |
| **D98** | Old Haru's ledger keeps his own name; dry humour thins out and turns sad by Area 3. | **Story aligns cleanly**, **but economy changes:** if weapons awaken through ghosts instead of being bought/dropped at Tier 2, Haru's shop loses a major coin sink (`D64`, `design doc:384`). | **Yes → C5** |
| **D99** | Half-legible script is the game's signature (never blank actionable text). | **Aligns & elevates:** dormant weapon names and fallen-warrior names can start half-erased and fill in as memories wake through Tide Cave. | No (optional flavour in `lore_update.md`) |
| **D100** | Story quest 2 at Pine Shore Shrine grants the weapon. | **Updated cleanly:** Quest 2 at Pine Shore Shrine becomes the Lancer / Swordsman class choice. | **Yes → C1** |
| **D101** | 24 side quests stay (16 fallback). | **Aligns** (just ensure no side quest drops a class-breaking sword/shield). | No |
| **D102** | Adopt: half-legible script, cultists as forgotten islanders, Gilded passives on 3rd mend only, Boss 3 takes the sword away, ledger UI look, hub warms as shrines restore. | **Two impacts:** (1) Boss 3 now takes the Ward's **awakened class weapon(s)** (pike+shield or twin blades); (2) story weapon awakening must define how Kintsugi mends (`D87`) and 3rd-mend Gilded passives carry over. | **Yes → C9, C13** |

---

## Conflicts & Open Choices (`C1–C13`)

### C1. Quest 2 shrine identity & class commitment (`D82`, `D100`)
- **What breaks:** `D100` awards a single sword at Pine Shore Shrine in quest 2; now quest 2 is the ruined-shrine choice between Lancer (pike + shield) and Swordsman (two shorter swords).
- **Options:**
  1. **Ruined shrine IS Pine Shore Shrine; permanent Chapter 1 lock:** Clearing and relighting Pine Shore Shrine locks the chosen class for the run (strongest weight for "inheriting their path" and replay value; fits the 7-shrine cap `D28`).
  2. **Ruined shrine IS Pine Shore Shrine; swappable at the altar:** Returning to Pine Shore Shrine out of combat lets the Ward lay down one path and take up the other (keeps separate awakening/gear state; lower friction for testing both).
  3. **Short trial bout before locking (or separate ruined chapel before Pine Shore Shrine):** Let the player swing each echo's weapons in a brief shrine phantom bout before committing — or place the two fallen warriors in a small ruined roadside chapel just before Pine Shore Shrine if you want Pine Shore Shrine itself to stay pristine.

---

### C2. Shiori's Tide Cave shield gift & the Tide Cave shield (`D82`, `D25`, `D97`)
- **What breaks:** Shiori previously handed the Ward his first shield at Tide Cave Shrine before Boss 1 alongside her violet-vs-red magic line (`D24`, `D25`). Only Lancer carries a shield now, and the Bell Warden's defeat now fully awakens the class weapon rather than dropping a Tier 2 shield.
- **Options:**
  1. **Shiori anchors Stage 2's weapon awakening at Tide Cave Shrine:** She lends shrine light so the chosen ghost can appear and strengthen the Lancer's pike+buckler or the Swordsman's twin blades right before the Bell Warden, delivering her violet/red warning (`D24`) in that same scene.
  2. **Shiori awakens the Level 4 defensive mastery:** At Tide Cave Shrine she unlocks **Shield Counter** for Lancer or sharpens the **Parry-Dodge follow-up** (`C3`) for Swordsman, keeping Tide Cave Shrine as a distinct pre-boss combat power-up.
  3. **No gear or skill gift from Shiori (healer + lore witness only):** Shiori serves strictly as Tide Cave's AI healer (`D23`), delivers the violet/red warning (`D24`), and owns the post-boss Bell Warden line (`D97`), while the class ghost alone handles weapon growth.

---

### C3. Swordsman defence without a shield (`D103`, `D89`, `D83`)
- **What breaks:** Under `D103`, blocking requires a shield in the shield slot. Because only the Lancer has a shield, the Swordsman has no block, no Guard Meter (`D89`), and no `Shield Counter` (`D83`).
- **Options:**
  1. **`Recommended (Proposal — not decided):` Dodge with a short parry window at its start (instead of block, Counter, and guard meter):** Pressing dodge right as a violet hit connects triggers a crisp twin-blade **parry spark** (0 damage, brief glint/chime, optional fast counter-slash or cooldown refresh); pressing earlier still evades cleanly. Red slams remain strictly unparryable (must clear the ring). Preserves `D103` ("only a shield blocks"), keeps violet-vs-red meaningful for Swordsman, and creates a sharp skill contrast against Lancer's hold-block.
  2. **Pure roll + higher offense (no parry window):** Swordsman relies solely on Space roll (possibly shorter cooldown) and compensates with higher DPS/crit and an offensive skill in place of Shield Counter. Simplest to build, but gives Swordsman no active reward for timing violet attacks.
  3. **Light cross-blade block with a half-size meter (amends `D103`):** RMB crosses both blades to block violet attacks with a smaller guard meter (`0.5× max HP`, no `+4` Defense) and a Twin Riposte skill. Easiest for players switching from Lancer, but breaks the clean rule that only Lancer can block.

---

### C11. Bare-fists stage defence before Quest 2 (`D1`, `D103`)
- **What breaks:** Before choosing Lancer or Swordsman in Quest 2, the Ward starts from zero with bare fists only and no shield (`D103`). Today's build gives the full `1.5 m` roll from minute 1, leaving no mechanical graduation from fists into the chosen class's defence.
- **Options:**
  1. **`Recommended (Proposal — not decided):` Simple sidestep during the bare-fists stage:** In Quests 1–2 (fists only), the player has a clean, readable **sidestep** (no block, no parry window yet) so new players learn enemy wind-ups and spacing first. At Quest 2, **Lancer** adds Shield Block + Guard Meter (and standard roll) while **Swordsman** upgrades footwork into the **parry-window dodge (`C3`)**.
  2. **Keep the current `1.5 m` roll unchanged from minute 1:** Zero extra animation or state work for the short 20-minute fists opening; Quest 2 simply adds class weapons (and shield block for Lancer / parry window for Swordsman).
  3. **Sidestep on RMB while fists-only, keeping Space roll:** Teaches RMB as the "defensive slot" early (sidestep for fists → block for Lancer → parry-dodge for Swordsman), while keeping Space as universal roll.

---

### C4. "No blocking in Area 1 until the Tide Cave shield" (`D46`, `D82`, `D103`, `D25`, `design doc:118`)
- **What breaks:** Area 1 (`Pine Shore`) was designed as a no-block zone through Quests 1–5 (`D25`: Quest 3 teaches dodging caster bolts because you lack a shield). Giving the Lancer pike + shield in Quest 2 introduces blocking halfway through Area 1, while Swordsman still cannot block.
- **Options:**
  1. **Accept asymmetric Area 1 after Quest 2:** Quests 1–2 are bare-fists + avoidance (`C11`) for everyone; from Quest 2 onward, Lancer learns blocking against Area 1's violet attacks while Swordsman practices parry-dodge (`C3`). Rewrite `D25` Quest 3 hint per class.
  2. **Delay the Lancer's buckler until Tide Cave:** At Pine Shore Shrine in Quest 2, the Fallen Knight's buckler is cracked/sealed; Lancer takes the one-handed pike alone through Area 1, and Shiori or the ghost restores the buckler at Tide Cave Shrine. Preserves a block-free Area 1 for both classes, at the cost of delaying Lancer's shield identity for ~2 hours.
  3. **Keep Quest 2 pike + shield, and add an early red unblockable in Area 1:** Lancer blocks violet swipes/bolts from Quest 2 onward, while a mini-threat in Area 1 uses a red-ring unblockable so Lancer still has to roll before Tide Cave.

---

### C5. Story weapon awakening (`D105`) vs. Boss 1 drops, Haru's shop, Tier 3 gear & coin sinks (`D61`, `D64`, `D66`, `D98`)
- **What breaks:** Decided `D105` replaces Boss 1's generic Tier 2 sword-and-shield drop with **full awakening of the inherited class weapon**. That also disrupts the rest of the Chapter 1 weapon ladder (`docs/Hakuyo-game-design.md:379–390`): Tier 1–3 shop weapons and shields accounted for **`1,430` of the `3,375` coins** in planned coin sinks (`60+40`, `200+130`, `600+400`), and `D64`/`D66` assume Haru sells and chests drop higher-tier swords and shields.
- **Options:**
  1. **Story weapon is your ONLY weapon all chapter (awakens through Tide Cave → Boss 1 → Boss 2 → Boss 3):** Remove swords/pikes/shields from Haru's shop and random drops completely. Rebalance coin sinks into armour (helmet, chest, boots, ring), bags, potions, Checkpoint Scrolls, and **Kintsugi mending / awakening catalysts** sold by Haru (`D98` stays vital).
  2. **Hybrid: Quest 2 → Boss 1 is story-awakened (Tier 1 → Tier 2), while Tier 3 (Area 3 / Haru) is forged or bought:** Tide Cave's ghost awakenings take the weapon smoothly to Tier 2, and at Level 7 Haru sells a Shrine-Iron upgrade / reforging blueprint (or Tier 3 class gear) to preserve the late-chapter coin sink.
  3. **Awakened class weapon + optional shop/chest variants:** The story weapon automatically scales to match Tier 2 at Boss 1, while Haru and chests offer alternate class-filtered side-grades (different secondary stats/looks) for players who want to spend coins on weapon variety.

---

### C6. Equipment slots for two shorter swords (`D5`, `D61`, `D91`, `D106`)
- **What breaks:** Today `equipment.gd` has 2 hand slots (`weapon` + `shield`, 6 active Chapter 1 stat slots total, `D5`, `D91`). Swordsman wields **two shorter swords** (`D106`) and **no shield**.
- **Options:**
  1. **Single paired "Twin Blades" item (weapon slot only; shield/off-hand slot locked for Swordsman):** Simplest for story awakening (`D105`) — one weapon awakens as a pair, never awkwardly upgrading left and right swords separately. Compensate the missing 6th stat slot directly inside the Twin Blades' stats or a class passive.
  2. **Main-hand + Off-hand slots (`weapon` + `offhand`):** Lancer equips Pike + Buckler; Swordsman equips Right Blade + Left Blade (both awaken together at ghost beats, or individually via Kintsugi). Keeps 6 stat slots and 1:1 Kintsugi capacity across both classes.
  3. **Paired Twin Blades in `weapon` + Swordsman Scabbard/Talisman in `offhand`:** Twin blades awaken as one unit while the 6th stat slot holds a buyable/mendable off-hand charm or scabbard, keeping Haru's 6-slot economy identical for both classes.

---

### C7. Defense (`+4` shield bonus, `D90`) & Shield max HP (`+1/+3/+5`, `D5`) balance gap
- **What breaks:** Lancer gets `+4` physical Defense (`D90`), `+1/+3/+5` max HP (`D5`), and a `1× max HP` guard meter (`D89`). On Chapter 1's small numbers (`3–5` damage in Area 1), Lancer (`5` Defense) takes the minimum `1` damage per hit even unblocked, while Swordsman (`1` Defense) takes `2–4` damage per hit with no guard meter.
- **Options:**
  1. **Clear tank vs. glass-cannon split:** Keep Lancer durable (`+4` Defense + guard meter) and give Swordsman noticeably higher DPS, faster twin chains, and higher base Crit Rate (e.g., `+5%`–`8%` crit) so skilful parry-dodging (`C3`) melts enemies faster.
  2. **Lower shield passive Defense & narrow the raw-hit gap:** Reduce shield passive Defense (e.g., `+2` instead of `+4`, letting the *Guard Meter* carry Lancer's durability) and give Swordsman a small defensive/HP offset on its off-hand or stance.
  3. **Defer exact Defense numbers to Phase 4 small-number retuning:** Keep `+4` in the POC arena (`14`-damage cultist) and balance both classes together once Tier A–C `3–5` damage values replace POC numbers.

---

### C8. Broken-world opening vs. aunt-at-18, inner circle & ferry-note backstory (`D15`, `D16`, `D17`, `D21`, `D22`, `D92`)
- **What breaks:** `D15–D17`, `D21`, `D22`, and `D92` establish that the Ward was raised by a hidden shrine-keeper aunt in a small house across the water, the cult's named inner circle killed her on his 18th birthday to stop her speaking, she pre-dated his entry in Old Haru's ledger, and he half-knows the script from her lullabies/embroidery. The new prompt says the hero *"wakes after something has happened to the world, and starts from zero with bare fists only"*.
- **Options:**
  1. **Merge both (preserves `D15–D17`, `D21`, `D22`, `D92`):** The catastrophe that shook the wider fading world (`D94`) struck around the same night the aunt was killed and the Ward's boat broke apart — he wakes alone on the dark shore with nothing left from before. Keeps Haru's pre-dated ledger (`D17`), the embroidery script (`D22`), and the late-game inner-circle murder mystery (`D16`, `D92`) completely intact.
  2. **Cold start, backstory delayed to Leaves:** Open strictly on the broken shore after the world-event with zero mention of the aunt in the intro; only later Leaves and Area 2–3 clues reveal who sent him and who killed her (`D16`, `D92`).
  3. **Replace the aunt/18th-birthday premise outright:** Rewrite `D15–D17`, `D21`, `D22`, and `D92` so the Ward wakes directly after the world broke with no aunt backstory; tie Haru's ledger (`D17`) and the half-legible script (`D99`) purely to the island's erased history.

---

### C9. Existing 7 skills (`D83`) & Boss 3 weapon-theft phase (`D102`)
- **What breaks:** `Crescent` and `Shield Counter` assume a sword + shield (`D83`), and Boss 3 steals "the sword" for a bare-fists phase (`D102`).
- **Options:**
  1. **Shared 5-skill core + 2 class-signature swaps:** Keep `Dash`, `Whirlwind`, `Ground Slam`, `Aggro Call`, and `Burst` shared (animated per weapon), and customize two class skills — **Lancer:** Piercing Wave + Shield Counter; **Swordsman:** Twin Crescent + Riposte/Flurry (`C3`). Boss 3 strips whichever awakened class weapon(s) the Ward carries.
  2. **Two fully distinct class skill kits:** Separate skill lists per class in `data/skills.json` (highest class identity, ~2× animation and tuning scope).
  3. **Minimal Chapter 1 split:** Keep 6 skills shared and replace only `Shield Counter` for Swordsman.

---

### C10. Combat arena (`D81`) & open PR #39 (`claude/pike-weapon`) alignment
- **What breaks:** Open PR #39 (`AGENT_NOTES.md:533`) adds the one-handed pike as a freely swappable second weapon beside a single `0.62 m` sword on the `I` screen (both paired with the buckler). The new design splits into **Lancer (pike + shield)** and **Swordsman (two shorter swords, no shield)**, which requires shorter twin-blade assets (`D106`), a `LeftHand` sword socket, and dual-wield animations.
- **Options:**
  1. **Arena as open QA sandbox, Campaign as class-locked:** Merge PR #39 as the Lancer pike foundation, keep the arena (`D81`) letting testers equip any item on `I`, and enforce Quest 2 class rules only in story mode.
  2. **Arena switches to 3 class presets (`Fists / Lancer / Swordsman`):** Match real campaign kits directly in the arena so tests always mirror true class constraints (never accidentally testing single-sword + shield once twin blades exist).
  3. **Two-stage rollout:** Land PR #39 first for Lancer pike+shield combat feel, then build the shorter twin swords (`D106`), `LeftHand` grip, parry-dodge (`C3`), and fists sidestep (`C11`) in a dedicated Swordsman milestone.

---

### C12. Class ghosts vs. Chapter 1 hints-only rule (`D93`) & Shiori's Bell Warden moment (`D97`)
- **What breaks:** Having the fallen warrior's ghost return several times through Tide Cave and later areas creates two narrative risks against `D92–D97`: (a) the ghost might say too much about the cultists being forgotten islanders, breaking `D93` (*hints only in Chapter 1*); and (b) a ghost speech right after Boss 1 could crowd Shiori's decided one-line reveal that the Bell Warden was her fellow keeper (`D97`).
- **Options:**
  1. **Strict lane split (ghost = combat/duty memory; Shiori = keeper tragedy):** Through Tide Cave, the ghost speaks only in terse, weathered fragments about holding the line / survival (never naming the cultists' origin, obeying `D93`). After Boss 1, **Shiori speaks her `D97` line first**, and the ghost gives only a silent nod or one-line weapon-awakening farewell afterward.
  2. **Ghost knew the Bell Warden before he was stretched (`D96`, `D97`):** At the pre-boss Tide Cave watch, the ghost drops a quiet hint recognizing the bell, setting up Shiori's post-boss `D97` reveal without stealing it.
  3. **Wordless ghost awakenings after Quest 2:** Only the Quest 2 shrine echo has spoken lines; Tide Cave awakenings are purely visual/audio (a brief apparition laying a hand on the weapon + a gold kintsugi chime + a new readable word in the weapon's name `D99`), leaving all Tide Cave dialogue strictly to Shiori and Old Haru.

---

### C13. Kintsugi mending (`D87`) & third-mend Gilded passives (`D102`) on an awakening weapon (`D105`)
- **What breaks:** Under `D87` and `D102`, Kintsugi mending is capped by gear tier (`1 / 2 / 3` mends) and only a Tier 3 item's third mend unlocks a Gilded passive. If the player keeps the *same* inherited class weapon as it awakens from Dormant (Tier 1) → Fully Awakened (Tier 2 at Boss 1) → later tiers, it is unspecified what happens to Kintsugi mends already applied to it.
- **Options:**
  1. **Mends carry forward & awakening unlocks the next mend slot:** Your inherited weapon starts with 1 mend slot (Tier 1); fully awakening at Boss 1 keeps your existing affix and opens mend slot 2 (Tier 2); a later awakening opens mend slot 3 (Tier 3 Gilded passive, `D102`). Feels great because players never regret mending their starter weapon.
  2. **Awakening resets/reforges the weapon cleanly (refunding or auto-rolling a stronger affix):** Each major awakening upgrades the weapon's base tier and refreshes its Kintsugi slots cleanly at the cost of re-rolling affixes (needs a clear UI warning if affixes change).
  3. **Keep Kintsugi strictly on armour/off-hand, and let ghosts handle weapon growth:** Weapon power grows purely via story awakenings (no coin mends on the weapon), while Kintsugi mending + Gilded passives live on armour, rings, and shields/charms (clean separation, though reduces weapon coin sinks from `D87`).
