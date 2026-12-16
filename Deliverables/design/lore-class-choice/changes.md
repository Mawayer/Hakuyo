# Exact Document Changes — Class Choice & Weapon Awakening Update

- **Target repo:** `C:\AI PROJECTS 2027\ChibiValley` (read-only audit; **no files edited**).
- **How to use:** After Lior settles the open choices in `conflicts.md` (`C1–C13`), paste each replacement below into the listed file (filling in any `[PENDING C#]` placeholder with the chosen option).
- **Decided beats written directly in (Lior, Dec 15):**
  1. Broken-world start from zero with bare fists only; Quest 2 class choice (**Lancer**: one-handed pike + shield; **Swordsman**: two shorter swords, no shield; only Lancer has a shield); hero stays alone; each class keeps a returning ghost.
  2. Big first boss (**Bell Warden**) at the end of a **long first dungeon (`Tide Cave`)**, well after Quest 2.
  3. **Story-driven weapon awakening:** the chosen ghost returns at key points through Tide Cave to strengthen the inherited weapon as its memory wakes; defeating Boss 1 fully awakens that class's weapon (replacing the old generic Boss 1 drop of a Tier 2 sword and shield).
  4. **Art note:** Swordsman uses **two swords, slightly shorter than the current `0.62 m` sword**.
- **Historical records left untouched:** `docs/V2-HANDOFF.md`, `docs/V2-PLAN.md`, `docs/V2-REVIEW.md`, `docs/QA_REPORT.md`, and `AntigravityInbox/01`–`08`.

---

## 1. `docs/Hakuyo-game-design.md`

### 1.1 Opening & Premise (`## Story and lore`, lines 58–63)

**Current text (lines 58–63):**
```markdown
The player is the Ward, who wakes on the beach of a dusk island. The island is Japan-inspired, and beyond it lies a wider, fading world (D94). Restoring the island's shrines pushes the cult back and returns the Leaves, fragments of an erased history called the Blank Years.

### Premise

- **Decided:** the player names the Ward. An aunt raised him in a small house, never told him the history of the world and promised to tell him at 18. She died on his 18th birthday, the day she was going to speak.
- **Decided:** she had arranged his passage to the island long before and left a note telling him to take it when she was gone. The boat broke up near the shore (D15).
```

**Replacement text:**
```markdown
The player is the Ward (`D95`), who wakes alone on the beach of a dusk island after something has broken across the wider, fading world (`D94`). He starts from zero with bare fists only. Restoring the island's shrines pushes the cult back and returns the Leaves, fragments of an erased history called the Blank Years.

### Premise

- **Decided:** the player names the Ward (`D95`). He wakes alone on the shore after a catastrophe has shaken the wider, fading world (`D94`), with no weapon, no shield and no companion beside him. [PENDING C8: reconcile with the aunt-at-18 / ferry-note premise in D15–D17, D21, D92.]
- **Decided:** in story quest 2, inside the ruined Pine Shore Shrine [PENDING C1: confirm same shrine as Pine Shore Shrine], the Ward finds two fallen warriors — a knight still gripping a one-handed pike and a shield, and a swordsman with two shorter blades. Each leaves a brief echo of their last moment and how they fought. Taking up one warrior's weapons inherits their path (**Lancer**: pike + shield, or **Swordsman**: two swords, no shield) and binds a quiet ghost who returns at key points while the Ward stays alone.
- **Decided:** the inherited weapon grows with the story. Through the long first dungeon (Tide Cave), the chosen warrior's ghost returns at key points to strengthen the weapon as their memory wakes; defeating the towering Bell Warden at the end of Tide Cave fully awakens that class's weapon (replacing the old generic Tier 2 sword-and-shield boss drop).
```

---

### 1.2 Characters table (`### Characters`, lines 98 & 103)

**Current text (lines 98 & 103):**
```markdown
| The Ward | Player | Built | Silver hair, amber eyes, crimson scarf, ivory surcoat with indigo trim, indigo trousers, tan boots, a leather belt and cross-strap; no horns or armour. Starts with fists only; earns the sword, then the buckler (dark metal, red ring). About 1.2 m tall |
```
```markdown
| Shiori, the shrine maiden spirit | AI healer in the first dungeon | Modelled, not in the game | Already dead and bound to the shrine, which is why she cannot die. Her name means "bookmark" (D23). The Bell Warden was her fellow keeper (D97) |
```

**Replacement text (replace line 98, keep line 103, append two rows after line 103):**
```markdown
| The Ward | Player | Built | Silver hair, amber eyes, crimson scarf, ivory surcoat with indigo trim, indigo trousers, tan boots, a leather belt and cross-strap; no horns or armour. Starts alone from zero with bare fists only; in story quest 2 chooses **Lancer** (one-handed pike + dark metal buckler) or **Swordsman** (two shorter swords, no shield). About 1.2 m tall |
```
```markdown
| Shiori, the shrine maiden spirit | AI healer in the first dungeon | Modelled, not in the game | Already dead and bound to the shrine, which is why she cannot die. Her name means "bookmark" (D23). The Bell Warden was her fellow keeper (D97) |
| The Fallen Knight (Lancer's Ghost) | Shrine echo (Lancer path) | Not modelled | Fell holding the step of Pine Shore Shrine with a one-handed winged pike and dark-iron buckler. Hands down the Lancer path in quest 2, returns through Tide Cave to awaken the weapon, and resurfaces briefly at later thresholds if chosen |
| The Fallen Swordsman (Swordsman's Ghost) | Shrine echo (Swordsman path) | Not modelled | Fell on the steps of Pine Shore Shrine with two shorter blades and no shield. Hands down the Swordsman path in quest 2, returns through Tide Cave to awaken the blades, and resurfaces briefly at later thresholds if chosen |
```

---

### 1.3 World table (`## World`, lines 118–119)

**Current text (lines 118–119):**
```markdown
| Area 1: Pine Shore | Combat area | Tier A | 1 to 4 | 5 story steps, 8 side requests; fists and dodge, then the sword in story quest 2; no block until the shield (D103); Haru's fine gives the first quests |
| Dungeon 1: Tide Cave | Dungeon | Tier A, boss 1 | 4 to 5 | Shiori the healer, who gives the shield before the boss; the clear gives the first readable Leaf |
```

**Replacement text:**
```markdown
| Area 1: Pine Shore | Combat area | Tier A | 1 to 4 | 5 story steps, 8 side requests; starts bare-fisted from zero [PENDING C11: fists sidestep], then inherits **Lancer** (pike + shield) or **Swordsman** (two shorter swords, no shield) at Pine Shore Shrine in story quest 2 [PENDING C4: Area 1 blocking rule]; Haru's fine gives the first quests |
| Dungeon 1: Tide Cave | Long first dungeon | Tier A, big boss 1 | 4 to 5 | Long road to the towering Bell Warden; Shiori the healer [PENDING C2: replaces shield gift]; class ghost returns at key points to awaken the inherited weapon, fully awakening it on the boss's defeat; the clear also gives the first readable Leaf |
```

---

### 1.4 Hero & Combat intro + Weapons section (`## Hero and combat`, lines 151 & 172–177)

**Current text (line 151):**
```markdown
Combat is the core of the game. The hero fights with a 3-hit combo (fists first, then the sword), a block backed by a guard meter, a dodge roll and skills on Q, E and R. Every value below is a default in the tuning data and can be changed; the POC reloads it live with F6.
```

**Replacement text:**
```markdown
Combat is the core of the game. The Ward starts with bare fists [PENDING C11: simple sidestep before choosing a class], then chooses one of two weapon paths in story quest 2: **Lancer** (one-handed pike + shield with a guard-meter block) or **Swordsman** (two shorter swords, no shield [PENDING C3: dodge with short parry window at start]), plus skills on Q, E and R. Every value below is a default in the tuning data and can be changed; the POC reloads it live with F6.
```

**Current text (lines 172–177):**
```markdown
### Weapons and how the hero gets them

- **Decided:** the hero starts with fists only. He earns the sword at Pine Shore Shrine in story quest 2 (D82, D100), and Shiori gives him the shield at the Tide Cave shrine before the Dungeon 1 boss (D82).
- **Decided:** the sword and the shield are items in the weapon and shield slots. Each shows and works only while equipped: with no sword he fights with fists and no sword appears anywhere, not even on his back; with no shield no buckler shows, and he cannot block (D91, D103).
- **Decided:** fists are the starting kit, a three-punch combo at 0.7×, 0.85× and 1.7× the weapon hit, against the sword's 1×, 1.2× and 2.4× (D33).
- **Decided, not built:** Boss 3 takes the sword away for a short phase, and the hero fights with fists to get it back (D102).
```

**Replacement text:**
```markdown
### Weapons and how the hero gets them

- **Decided:** the Ward wakes alone and starts from zero with bare fists only. In story quest 2, inside the ruined Pine Shore Shrine, he finds two fallen warriors and chooses one path: **Lancer** (one-handed pike + shield) or **Swordsman** (two shorter swords, no shield — **art note:** twin blades slightly shorter than the current `0.62 m` sword). Only the Lancer has a shield. [PENDING C1: permanent vs. swappable choice; PENDING C2: Shiori's Tide Cave role.]
- **Decided:** the inherited weapon grows with the story. On the long way through Tide Cave, the chosen warrior's ghost returns at key points to strengthen the weapon as their memory wakes; defeating the Bell Warden fully awakens the class weapon (replacing the old generic Tier 2 sword-and-shield boss drop).
- **Decided:** weapons and shields are real equipped items (`D91`). With no weapon equipped the Ward fights with bare fists and carries nothing on his back. Only a hero with a shield equipped can block (`D103`). [PENDING C6: twin-blade slot & Kintsugi layout.]
- **Decided:** fists are the starting kit until quest 2, weaker than armed combos (`D33`). [PENDING C11: simple sidestep during the bare-fists stage.]
- **Decided, not built:** Boss 3 strips away the Ward's awakened class weapon(s) for a short phase, forcing him back to bare fists until he reclaims them (`D102`).
```

---

### 1.5 Basic attack & Block (`### Basic attack` line 181, `### Block` lines 199–206)

**Current text (line 181):**
```markdown
A three-hit combo on the left mouse button, with fists or the sword. The first two hits are quick; the third is a heavy finisher with a longer lunge and more knockback. Presses are buffered for 0.25 s, hits 1 and 2 can chain from 0.30 s, a click after hit 3 (from 0.44 s) restarts the combo, and the attack snaps up to 25° toward an enemy in front. Attacks can be cancelled into movement, and attacking from a raised block drops it (D36, D37). Damage: a whole number is rolled between the low and high weapon hit, then the combo or skill multiplier and the crit apply (D48).
```

**Replacement text:**
```markdown
An attack combo on the left mouse button: bare fists until quest 2, then either the **Lancer's** one-handed pike thrust combo or the **Swordsman's** twin-blade combo (using two shorter matched swords). Presses are buffered for 0.25 s, attacks snap up to 25° toward an enemy in front, attacks cancel into movement, and (for the Lancer) attacking from a raised block drops it (`D36`, `D37`). Damage: a whole number is rolled between the low and high weapon hit, then the combo or skill multiplier and the crit apply (`D48`).
```

**Current text (lines 199–206):**
```markdown
- **Decided, built:** the right mouse button raises the buckler and covers a fixed 120° arc in front, 60° on each side (D84). The hero stands still while blocking and is not knocked back.
- **Decided, built:** blocking needs a shield in the shield slot. With fists only, or the sword alone, the button does nothing and the guard meter bar is hidden (D103).
...
- Shield Counter is a skill, not a block bonus: it needs a shield and can be used within 1.5 s after any successful block.
```

**Replacement text (lines 199–200 & 206):**
```markdown
- **Decided, built (Lancer):** the right mouse button raises the buckler and covers a fixed 120° arc in front, 60° on each side (`D84`). The hero stands still while blocking and is not knocked back.
- **Decided, built:** blocking needs a shield in the shield slot (`D103`). Only the **Lancer** carries a shield; bare-fisted heroes and the **Swordsman** cannot block and have no guard meter. [PENDING C3: Swordsman parry-window dodge; PENDING C11: fists simple sidestep; PENDING C7: Defense balance.]
...
- Shield Counter is a Lancer skill, not a passive block bonus: it needs a shield and can be used within 1.5 s after any successful block. [PENDING C3 / C9: Swordsman counterpart.]
```

---

### 1.6 Skills (`## Skills`, lines 243–250)

**Current text (lines 243–250):**
```markdown
The hero learns 7 skills automatically; there are no skill points and no skill tree in chapter 1. He equips any learned skill into the Q, E and R slots, so skill data stays separate from the keys. A new skill fills the first empty slot and can be swapped out of combat (D57). A skill without MP or off cooldown does nothing but shake its icon. Skills hit for a multiple of the weapon hit, so they grow with level and gear.

| Skill | Unlock level | Damage | MP | Cooldown | What it does | Status |
| --- | --- | --- | --- | --- | --- | --- |
| Crescent | With the sword (D83) | 2.2× the weapon hit | 9 | 3 s | A red and violet slash wave, 1.2 m wide, that flies 6 m at 14 m/s | Decided |
| Dash | 2 | 2.6× | 10 | 5 s | A 3.6 m dash toward the aim, hitting everything on a 1.0 m wide path; invulnerable while dashing | Decided |
| Whirlwind spin | 3 | 1.8× | 10 | 6 s | A spin that hits everything within 2.0 m of the hero | Decided |
| Shield Counter | 4, or with the shield if later (D83) | 2× plus a 1.5 s stun | 0 | 4 s | A 0.45 s shield bash hitting a 90° cone with 1.6 m reach, usable within 1.5 s after any successful block; no perfect-block timing | Decided |
```

**Replacement text:**
```markdown
The Ward learns skills automatically for his chosen class; there are no skill points and no skill tree in chapter 1. He equips any learned skill into the Q, E and R slots, so skill data stays separate from the keys. A new skill fills the first empty slot and can be swapped out of combat (`D57`). A skill without MP or off cooldown does nothing but shake its icon. Skills hit for a multiple of the weapon hit, so they grow with level and weapon awakenings. [PENDING C9: shared core + class swaps vs. separate class kits.]

| Skill | Unlock level | Damage | MP | Cooldown | What it does | Status |
| --- | --- | --- | --- | --- | --- | --- |
| Crescent *(or Lancer opener)* | On choosing class in quest 2 (replaces D83) | 2.2× the weapon hit | 9 | 3 s | A red and violet wave, 1.2 m wide, flying 6 m at 14 m/s [PENDING C9: pike thrust-wave vs. twin-blade arc] | Decided / Pending C9 |
| Dash | 2 | 2.6× | 10 | 5 s | A 3.6 m dash toward the aim, hitting everything on a 1.0 m wide path; invulnerable while dashing | Decided |
| Whirlwind spin | 3 | 1.8× | 10 | 6 s | A spin that hits everything within 2.0 m of the hero | Decided |
| Shield Counter *(Lancer)* / *[Swordsman counterpart]* | 4 (or Tide Cave beat, [PENDING C2, C3]) | 2× plus a 1.5 s stun | 0 | 4 s | Lancer: 0.45 s shield bash after any successful block. Swordsman: [PENDING C3 / C9: parry-dodge follow-up or replacement skill] | Pending C3 / C9 |
```

---

### 1.7 Bosses & Healer companion (`### Bosses` line 294–296, `### Healer companion` line 303)

**Current text (line 296):**
```markdown
**Decided, not built:** the Bell Warden was the Tide Cave keeper beside Shiori, who says one line after the fight (D97). Boss 3 takes the hero's sword for a short phase, and braziers are a later set piece for Boss 2 (D102).
```

**Replacement text:**
```markdown
**Decided, not built:** the Bell Warden is big (`D96`) and sits at the end of a long first dungeon (`Tide Cave`), well after the Quest 2 class choice. He was the Tide Cave keeper beside Shiori, who says one line after the fight (`D97`), and defeating him fully awakens the Ward's inherited class weapon (replacing the old generic Tier 2 sword-and-shield boss drop). Boss 3 takes the Ward's awakened class weapon(s) away for a short bare-fists phase, and braziers are a later set piece for Boss 2 (`D102`).
```

**Current text (line 303):**
```markdown
| Where | Only in dungeon 1; she appears when the hero enters and gives him the shield at its shrine. The hub, the areas and dungeons 2 and 3 are solo |
```

**Replacement text:**
```markdown
| Where | Only in dungeon 1 (Tide Cave); she appears when the Ward enters. [PENDING C2: replaces her old shield hand-off now that only the Lancer carries a shield.] The hub, the areas and dungeons 2 and 3 are solo |
```

---

### 1.8 Items and economy (`### Gear and fashion` line 369 & `### Coins and the merchant` line 390)

**Current text (line 369):**
```markdown
- **Decided:** 10 stat slots: weapon, shield, helmet, chest, gloves, boots, necklace, two rings and a charm. Chapter 1 fills six: weapon, shield, helmet, chest, boots and one ring, with one item per slot per tier, 18 in all (D5, D61). Gloves, necklace, the second ring and the charm are defined but stay empty. Only the weapon and shield change the hero's model (the sword and buckler sockets). Tier names are Driftwood, Cedar and Shrine-Iron; bags are the Ferry Satchel, Cedar Pack and Keeper's Trunk (D62).
```

**Replacement text:**
```markdown
- **Decided:** 10 stat slots: weapon, off-hand/shield, helmet, chest, gloves, boots, necklace, two rings and a charm. Chapter 1 fills six active slots (`D5`, `D61`), adapted to the chosen class (**Lancer**: one-handed pike + shield; **Swordsman**: two shorter matched swords, no shield [PENDING C6: paired weapon item vs. main-hand + off-hand blade]). The inherited class weapon grows through ghost awakenings in Tide Cave and fully awakens when Boss 1 falls, replacing the old generic Tier 2 sword-and-shield boss drop [PENDING C5: how Haru's shop and Tier 3 weapons interact with story awakening]. Only equipped weapons and shields change the hero's model. Tier names are Driftwood, Cedar and Shrine-Iron; bags are the Ferry Satchel, Cedar Pack and Keeper's Trunk (`D62`).
```

**Current text (line 390):**
```markdown
- **Decided:** one merchant, Old Haru at the hub, buys junk and sells potions, gear and bags (D26). Gear and potions sell for 25%, and a Checkpoint Scroll costs 15 coins. He offers no sword or shield before the hero has earned one, and no drop or chest gives one early (D64, D66).
```

**Replacement text:**
```markdown
- **Decided:** one merchant, Old Haru at the hub, buys junk and sells potions, gear and bags (`D26`). Gear and potions sell for 25%, and a Checkpoint Scroll costs 15 coins. He offers no weapons or shields before quest 2, and no drop or chest gives one early (`D64`, `D66`). [PENDING C5: adjust shop weapon stock / coin sinks now that the class weapon awakens through the story.]
```

---

### 1.9 Open questions (`## Open questions`, lines 486–499)

**Current text (lines 486–499):**
```markdown
### Story and quests

- [ ] How much does chapter 1 reveal about who the aunt was? (OD-2)
- [ ] Does Shiori appear at the later shrines after Tide Cave? (OD-6)
- [ ] Do shrines, boards and landmarks give quests, besides people? (OD-5)
- [ ] How far do the display renames go beyond "the Ward"? (OD-7)

### Items and combat

- [ ] What replaces the armour rewards of two Area 1 side quests? (OD-3, D67)
- [ ] Aggro Call's new level and what it does. (OD-4)
- [ ] Does anything in chapter 1 inflict Burn? (OD-8)
- [ ] What each third-mend Gilded passive does.
```

**Replacement text:**
```markdown
### Story and quests

- [ ] How does the broken-world opening reconcile with the aunt-at-18 / ferry-note / inner-circle backstory (`D15–D17`, `D21`, `D92`)? (`conflicts.md` C8; OD-2)
- [ ] Is the ruined shrine in quest 2 the same place as Pine Shore Shrine, and is the class choice permanent, swappable, or trial-first? (`conflicts.md` C1)
- [ ] What replaces Shiori's Tide Cave shield gift, and how do the class ghosts interact with Shiori and the Bell Warden (`D97`, `D93`)? (`conflicts.md` C2, C12)
- [ ] Does Shiori appear at the later shrines after Tide Cave? (OD-6)
- [ ] Do shrines, boards and landmarks give quests, besides people? (OD-5)
- [ ] How far do the display renames go beyond "the Ward"? (OD-7)

### Items and combat

- [ ] Swordsman defence (proposal: dodge with a short parry window at its start, replacing block / Shield Counter / guard meter) and `+4` shield Defense balance (`D90`, `D103`). (`conflicts.md` C3, C7)
- [ ] Bare-fists stage defence (proposal: simple sidestep before choosing a class in quest 2) and Area 1 blocking rule for Lancer. (`conflicts.md` C11, C4)
- [ ] How story-driven weapon awakening interacts with Haru's weapon/shield shop stock, Tier 3 progression, and Kintsugi mending (`D64`, `D66`, `D87`, `D102`). (`conflicts.md` C5, C6, C13)
- [ ] What replaces the armour rewards of two Area 1 side quests? (OD-3, D67)
- [ ] Aggro Call's new level and what it does. (OD-4)
- [ ] Does anything in chapter 1 inflict Burn? (OD-8)
- [ ] What each third-mend Gilded passive does.
```

---

## 2. `AntigravityInbox/04_decisions.md`

*(Preserve D1–D103 history; append superseding notes on affected rows and add `## D104` at the bottom once Lior resolves `conflicts.md`.)*

### 2.1 Superseding notes on existing rows

| Row | Current text (excerpt) | Append at end of row once applied |
| --- | --- | --- |
| `D15` (line 30) | `The aunt had arranged his passage long before... The boat broke up near the shore` | ` **Review under D104 [PENDING C8]:** reconcile with the broken-world awakening.` |
| `D25` (line 40) | `quest 1 teaches the fist combo and dodge... quest 3 teaches dodging the caster's bolts... Shiori's violet and red line is spoken as she hands over the shield` | ` **Replaced in part by D104+ [PENDING C2, C4, C11]:** quest 2 is the Lancer/Swordsman shrine choice; Shiori no longer hands over the first shield.` |
| `D33` (line 48) | `the Knight's starting kit until he earns the sword (D82)` | ` **Updated by D104:** The Ward's starting kit until quest 2's class choice.` |
| `D46` (line 61) | `The gauge bar stays hidden, and there is no block, until the Knight has the shield (D82).` | ` **Updated by D104+ [PENDING C3, C4]:** Lancer only; Swordsman has no shield.` |
| `D61` (line 76) | `One per active slot per tier: 18 items.` | ` **Replaced by D104+ [PENDING C5, C6]:** adjusted for awakening class weapons (pike + shield vs. two shorter swords).` |
| `D64` (line 79) | `The merchant offers no swords until the Knight has earned the sword, and no shields until he has the shield (D82).` | ` **Replaced by D104+ [PENDING C5]:** weapon grows via ghost awakenings; shop weapon/shield stock awaits C5.` |
| `D66` (line 81) | `No sword drops or appears in a chest or boss reward until he has earned the sword...` | ` **Replaced in part by D104 [PENDING C5]:** Boss 1's generic Tier 2 sword/shield drop is replaced by full awakening of the class weapon.` |
| `D82` (line 104) | `He earns the sword when he restores Pine Shore Shrine... Shiori, the shrine maiden, gives him the shield at the Tide Cave shrine before the Dungeon 1 boss.` | ` **Replaced by D104 [PENDING C1, C2, C4]:** Quest 2 at the ruined shrine grants Lancer (pike + shield) or Swordsman (two shorter swords); Shiori no longer gives a generic first shield.` |
| `D83` (line 110) | `Crescent unlocks when he earns the sword (D82)... Shield Counter unlocks with the shield or at level 4` | ` **Replaced by D104+ [PENDING C3, C9]:** class opener unlocks in quest 2; Shield Counter is Lancer-only.` |
| `D87` (line 121) | `Kintsugi mends are capped by gear tier (1 / 2 / 3).` | ` **Review under D104 [PENDING C13]:** clarify how Kintsugi mends carry across story weapon awakenings.` |
| `D90` (line 133) | `Base Defense 1; the shield adds 4 to it.` | ` **Review under D104 [PENDING C7]:** only Lancer wears a shield.` |
| `D91` (line 141) | `The sword and the shield are real items in the weapon and shield slots` | ` **Updated by D104 [PENDING C6]:** covers Lancer (pike + shield) and Swordsman (two shorter swords, no shield).` |
| `D100` (line 163) | `Story quest 2, at Pine Shore Shrine.` | ` **Updated by D104:** Quest 2 at Pine Shore Shrine is the Lancer / Swordsman class choice.` |
| `D102` (line 165) | `a boss that takes the sword away` | ` *(Boss 3 takes the Ward's awakened class weapon(s) away — pike/shield or twin swords.)*` |
| `D103` (line 177) | `No. Blocking needs a shield in the shield slot.` | ` **Note under D104 [PENDING C3]:** only Lancer carries a shield; Swordsman has no shield or guard meter.` |

### 2.2 New section to append at end of `AntigravityInbox/04_decisions.md` (after line 179)

```markdown
## D104 to D106: Class choice & awakening weapons (Lior, Dec 15)

| # | Question | Decision (Decided (Lior, Dec 15)) |
| --- | --- | --- |
| D104 | Hero's start and class choice in quest 2 | The Ward (`D95`) wakes alone after something has happened to the world and starts from zero with bare fists only. In quest 2 at the ruined shrine he finds two fallen warriors — a knight gripping a one-handed pike and a shield, and a swordsman with two shorter blades — each leaving a short echo. Taking up their weapons inherits **Lancer** (pike + shield) or **Swordsman** (two swords, no shield) and a ghost who can return later while the Ward stays alone. Only the Lancer has a shield. Replaces the single-sword quest 2 grant in D82/D100. |
| D105 | First dungeon pacing & story weapon awakening | The first boss (Bell Warden) is big and sits at the end of a long first dungeon (Tide Cave), well after quest 2. The inherited class weapon grows with the story: through the first dungeon, the fallen warrior's ghost returns at key points to strengthen the weapon as their memory wakes, and beating Boss 1 fully awakens it. Replaces the old generic Boss 1 drop of a Tier 2 sword and shield. |
| D106 | Swordsman twin blades art scale | The Swordsman fights with two swords, slightly shorter than the current `0.62 m` sword (art/prop target `~0.48–0.54 m` matched pair). |
```

---

## 3. `AntigravityInbox/09_open_questions_settled.md`

**Current text (lines 4–5):**
```markdown
The same decisions are D14 to D88 in `04_decisions.md`. `Q<n>` refers to `Deliverables/questions.md`; `G<n>` to `08_combat_gap_audit.md` (PR #11).
Nothing in `Deliverables/`, the design doc or the game changed.
```

**Replacement text:**
```markdown
The same decisions are D14 to D88 in `04_decisions.md`. `Q<n>` refers to `Deliverables/questions.md`; `G<n>` to `08_combat_gap_audit.md` (PR #11).
Historical Dec 13 record: D15, D25, D33, D46, D61, D64, D66, D82, D83 and D87 are later updated by D100, D103 and D104–D106 (class choice & weapon awakening) in `AntigravityInbox/04_decisions.md`.
```

---

## 4. `docs/Hakuyo-project-plan.md`

### 4.1 Change list rows 12, 18, 23 (lines 54, 60, 65)

**Current text (lines 54, 60, 65):**
```markdown
| 12 | Skill table with 7 skills, unlock levels, equip-any-skill into Q, E, R, all built new (Crescent, Dash, Whirlwind spin, Shield Counter, Aggro Call, Ground slam, Burst) | Skills | 3 |
```
```markdown
| 18 | Loot and economy: drop tables, five rarity tiers, F to pick up loot and coins, coins, one merchant, 10 gear slots, fashion layer data, expandable bags | Items and economy | 4 |
```
```markdown
| 23 | Content for area 1: 5 story steps, 8 side requests, boss 1, first Leaves, first shrine restore, one music track | Content plan | 5 |
```

**Replacement text:**
```markdown
| 12 | Class-aware skill table (Lancer vs. Swordsman kits, [PENDING C3, C9]), unlock levels, equip-any-skill into Q, E, R | Skills | 3 |
```
```markdown
| 18 | Loot, weapon awakening and economy: story-awakening class weapons (pike+shield / twin shorter swords) replacing generic Boss 1 T2 weapon/shield drops [PENDING C5, C6], five rarity tiers, F to pick up loot and coins, coins, one merchant, 10 gear slots, fashion layer data, expandable bags | Items and economy | 4 |
```
```markdown
| 23 | Content for area 1 & long Tide Cave dungeon: 5 story steps (including Quest 2 ruined-shrine class choice), 8 side requests, ghost weapon-awakening beats through Tide Cave, big Bell Warden boss awakening the class weapon, first Leaf, first shrine restore, one music track | Content plan | 5 |
```

### 4.2 Asset checklist (lines 135 & 147)

**Current text (lines 135 & 147):**
```markdown
- [x] Sword and buckler
...
- [ ] Old Haru model and portrait; portraits for other speakers
```

**Replacement text:**
```markdown
- [x] Sword and buckler *(add one-handed pike for Lancer; art note D106: Swordsman uses two swords slightly shorter than the current `0.62 m` sword, with both `RightHand` and `LeftHand` grips and dual-wield clips; add awakened kintsugi/glow visual states for both class weapons)*
...
- [ ] Old Haru model and portrait; portraits for Shiori and the two fallen-warrior ghosts (Fallen Knight, Fallen Swordsman)
- [ ] Ruined shrine set dressing (two resting fallen-warrior props for Quest 2)
```

---

## 5. `README.md`

**Current text (line 82):**
```markdown
**Gear.** The hero earns his weapons (D82, D91). The sword and the buckler are items in a **weapon slot** and a **shield slot** (`scripts/core/equipment.gd`), each shown and usable only while equipped. With the weapon slot empty he fights with fists and no sword is shown, not even on his back. With the shield slot empty there is no buckler and no shield Defense bonus; he cannot block (D103), and the guard meter bar is hidden. A new game has both slots empty. A story quest calls `Game.grant_item(id)` (`item_t1_weapon_sword`, later `item_t1_shield_buckler`), which equips the item the first time; `Game.story_gear.equip(id)` / `unequip(slot)` move it, `Game.reset_story_gear()` is the new-game state, and a change waits for a running swing to end. The combat arena (D81) has its own gear, both equipped, whatever the story has. The **I** screen above is the only way to change gear and the only inventory UI (F10's gear cycle and Q's sword / fists switch were removed after the Dec 15 playtest), and nothing is saved to disk. The sections below describe the fully armed hero.
```

**Replacement text:**
```markdown
**Gear.** In the campaign design (`D104–D106`), the Ward starts alone from zero with bare fists only and chooses **Lancer** (one-handed pike + shield) or **Swordsman** (two shorter swords, no shield) in story quest 2; only the Lancer carries a shield (`D103`), and the inherited weapon awakens through the long Tide Cave dungeon up to the Bell Warden. In the current combat POC (`scripts/core/equipment.gd`), weapons and the buckler are equipped items in the weapon and shield slots — with no weapon equipped he fights with fists, and with no shield equipped he cannot block and the guard meter is hidden. A new game starts with both slots empty; the combat arena (`D81`) starts armed for testing [PENDING C10]. The **I** screen is the only way to change gear, and nothing is saved to disk. The sections below describe the currently built arena hero.
```

---

## 6. `PLAYTEST.txt`

**Current text (lines 96–97):**
```markdown
Blocking needs the shield equipped (D103): with it off on the I screen, RMB and E do
nothing in both modes.
```

**Replacement text:**
```markdown
Blocking needs the shield equipped (D103): with it off on the I screen, RMB and E do
nothing in both modes. (In the campaign class choice D104, only the Lancer carries a
shield; the Swordsman fights with two shorter swords and no shield.)
```

---

## 7. `Deliverables/design/one_handed_pike_plan.md`

**Current text (lines 12–14):**
```markdown
## 1. Goal & Design Intent

Replace the hero's (`The Ward`, `1.20 m` chibi rig) current `0.62 m` one-handed short sword with a **one-handed pike / winged spear (jumonji-yari)** wielded in the right hand alongside the buckler in the left hand (TERA Lancer feel: one-handed polearm + shield, balanced with a forward-projecting shaft/spearhead and a counterweight butt extending behind the wrist).
```

**Replacement text:**
```markdown
## 1. Goal & Design Intent

Provide the **Lancer** class's primary weapon (`D104`): a **one-handed pike / winged spear (jumonji-yari)** wielded in the right hand alongside the dark-iron buckler in the left hand (TERA Lancer feel). Under the Dec 15 class-choice update, the Ward chooses between **Lancer** (one-handed pike + shield) and **Swordsman** (two swords slightly shorter than the current `0.62 m` sword, no shield, `D106`) in story quest 2, and the chosen weapon awakens across Tide Cave (`D105`) rather than replacing the sword as a single global weapon.
```
