# Hakuyō: second opinion on the creative proposals and the quest rework

Dec 14, 2026 · Claude Code (review session, read-only) · **Status: Proposal.** Lior decides everything here.

**Read:**
- `Deliverables/content/fresh_eyes_review.md`, mainly §8 (seven proposals and the §8.3 matrix)
- `Deliverables/design/quest_rework.md`, including OD-1 to OD-9
- `AntigravityInbox/04_decisions.md` (D1 to D90)
- D91 from PR #24, not merged yet
- `docs/Hakuyo-game-design.md` and the plan's roadmap
- The agent notes up to 16:02

**Not done:** no code, git or Godot.

**Labels:**
- **Verdicts:** *adopt*, *adopt with changes*, *later* or *reject*.
- **Effort:** **S** fits one focused session; **M** takes one or two PRs; **L** takes three or more.
- **Phases:** the roadmap's, 1 to 7. Phase 3 is combat depth (packs, caster, summoner, skills, statuses, boss test). Phase 5 is the Area 1 slice, with the dialogue box and quest log.

## 0. In short

- **The two strongest ideas are cheap.** The cultists as forgotten islanders, with Haru's ledger as his own defence against forgetting (P2), and the half-legible script (P1). Both turn the premise (names eaten, history erased on purpose) into something the player feels. Both need a guard rail, covered in §1.
- **Most of §8.3's effort figures assume systems that don't exist yet:**
  - the dialogue box (Phase 5)
  - statuses, caster bolts, summoners and skills (Phase 3)
  - bosses (Phase 3 test, Phases 5 and 6 for real)
  - Kintsugi (Phase 4)

  So "Small" mostly means "small once the system is there". The order below follows that.
- **Conflicts with decided work:**
  - **P3 (Gold Seam)** rewards blocking on top of D89, where a block already costs 0 HP. It also duplicates Shield Counter.
  - **P4A (faster sheathed run)** breaks the fixed movement speed.
  - **P7's shop-sold scarf dyes** break D7 and D59.
  - **P5's bell stun** has to respect D55 for bosses.
  - **`quest_rework.md` predates D91 (PR #24).** The hero can now block bare-fisted, and the sword and shield are items in slots, not flags. §0, §4.2 and task Q3 need a pass. Most of Q3 is already built by #24.
- **Boss 1 is too punishing as specced.** Burn on the red slam (OD-8) at the spec's numbers takes about 40% of a level-4 hero's HP from one slam, against the doc's 30% target. See §2.

## 1. The seven proposals

### P1. The Unwritten Script: words written back as the hero decodes Leaves

**Summary:** forgotten words (place names, boss titles, plaques, words Haru can't say) show as blank brush strokes with a hollow blip. Each restored shrine or Leaf writes a tier of them back everywhere. Old slabs become readable later and reveal optional secrets.

**Verdict: adopt with changes.** It is the design doc's own line 71 ("later dialogue and inscriptions become readable") made playable. It fits D18 (the evil eats names), D21 (erasure as a shield) and D22 (the half-familiar script). It also costs no 3D work.

**Changes:**
- **Never blank anything the player needs to act on:** quest goals, the quest log, item stats, controls, or a boss tell that is required to win. Hidden text may only gate optional rewards (caches, margin notes, ledger entries).
- **Use three unlock tiers**, one per Leaf (D8 makes the first readable Leaf the Dungeon 1 clear). Seven shrine tiers would be too fine to notice.
- **Draw blanks as faded or scraped brush strokes** of the right length, not `░` boxes, so screenshots look intentional. Keep them legible as "blank" under high contrast and every text size (D73).
- **Keep §8.2's mid-sentence Haru stops rare.** If he blanks every few lines, it turns into a gag.

**Effort:**
- Writing rule: S, now. Tag erasable words in the data while the dialogue is written.
- Display filter: M, with the dialogue box in Phase 5. A markup tag in `dialogue.json` and `world.json` text, resolved at display time against a saved "script tier".
- The boss name bar: S.

**Touches:** the dialogue box (not built), data text markup, the HUD boss name, the save. **Conflicts:** none.

### P2. What's under the skull masks: cultists as erased islanders, Haru's ledger as his defence

**Summary:**
- The masked cultists are islanders who gave up their names to hide, until nothing human was left. They bow at stumps and shake Haru's abacus from muscle memory.
- A white leaf rises when one dies. Rare whispers appear after Leaf 1.
- Haru writes everything down so he doesn't forget his own name.
- A Shiori line makes the boss's stretched proportions deliberate horror.

**Verdict: adopt with changes (canon: Lior decides, Q1 and Q2 in §3).** It costs almost nothing and turns Hour-1 comedy into Hour-6 grief. It explains the masks, the dusk rituals (D22) and Haru's obsession in one stroke.

**Changes:**
- **Keep a culprit for D16.** D16 says the evil's followers killed the aunt on purpose, and mindless erased islanders can't carry that. Make the masked rank and file the emptied victims, plus a small inner circle who keep their names by taking others'. The inner circle killed her and stays offscreen in Chapter 1. Killing cultists then reads as releasing them, which keeps pillar 5 ("grieving, not grim-dark").
- **Hint in Chapter 1, don't explain.** Use the white leaf on death, rare whispers after Leaf 1 and Haru's line late in Area 3. The explicit reveal belongs to Chapter 2.
- **Treat the boss line about proportions as an art-direction call (Q5).** Use it only if the bosses keep their current 1:5 meshes.

**Effort:** S. Writing, a white-leaf particle added to the existing violet-mote death dissolve (D41), and a whisper popup reusing the damage-number popup.

**Touches:**
- the lore section and the cult entry in the design doc ("masked cultists possessed by the evil")
- dialogue and quest text
- the monster death effect

**Conflicts:** D16 (handled by the inner circle) and the design doc's cult wording.

### P3. Combat Kintsugi: Gold Seam stacks and Gilded passives

**Summary:**
- **Gold Seam:** each blocked attack adds a stack, up to 3. The next finisher or skill spends them for +15% damage per stack and interrupts casters.
- **Gilded passives:** the final mend gives each item a small passive. The edge sparks gold on hit 3; the rim makes a knockback ring on guard break and shortens the break stagger; the haori lets a potion refill the guard meter.

**Verdict, Gold Seam: later, and reworked.** Under D89 a block already costs 0 HP, and the meter equals max HP. Shield Counter (2× damage and a 1.5 s stun, usable within 1.5 s of any block) is already the reward for blocking. A second reward for the same act makes standing and blocking stronger than the roll, which D1's whole design leans on. If it comes back, fold it into Shield Counter: blocks charge the counter, and the counter spends the stacks. Then there is one system, not two. Decide after Phase 3 playtests of Shield Counter. With D91 a bare-fisted block would also build stacks, which is fine but worth knowing.

**Verdict, Gilded passives: adopt with changes (for Phase 4, with Kintsugi).**
- **Give passives only on the third mend.** D87 caps Tier 1 items at one mend, so "final mend" would hand a passive to every mended Driftwood item for about 10 coins. With the third mend only Tier 3 (Shrine-Iron) items qualify, which makes Gilded Tier 3 gear the late-chapter chase and a real coin sink (fresh-eyes §7.2).
- **The rim's "break stagger 0.5 → 0.3 s" changes a D89 number.** Lior has to approve it. The knockback ring alone is fine.

**Effort:** Gold Seam M. Passives S as data, plus M of code once Kintsugi exists.

**Touches:**
- `hero.gd` combat, the HUD (stack pips) and combat tuning
- the affix table in `items.json`
- Kintsugi (not built)

**Conflicts:** D89 (the break stagger), Shield Counter (overlap), D6 and D87 (the affix pool).

### P4. Keep fists alive after minute 25

**Summary:**
- **(A)** Running sheathed or bare-handed is 12 to 15% faster, and a palm sweep shoves Shades or rings bells.
- **(B)** In Boss 3's phase 2 the sword is erased for 12 s, and the hero fights with fists to get it back.

**Verdict, A: reject.**
- **It breaks a decided rule.** The design doc fixes movement speed ("one run pace", "Movement speed stays fixed"), and D1 settles 3.0 against 4.2 m/s in Phase 5.
- **Players would toggle constantly.** A faster unarmed run makes swapping a chore.
- **Sheathed isn't unarmed.** Under D91 the calm stance with the sword on the back is still "equipped", so "sheathed" and "unarmed" are different states.
- **The real issue is travel pace.** That belongs to the Phase 5 speed decision.
- **Fists aren't wasted anyway.** They stay the opening kit, the arena keeps them (D81), and #24 kept the bare-fist block.

**Verdict, B: adopt (Phase 6, with Boss 3).** D91's `story_gear.unequip`/`equip` makes it cheap and save-safe.

**Changes:**
- **Lock equipping during the phase**, so a menu or the F10 debug key can't undo it.
- **Size the two mask targets for punches.** At 0.7×, 0.85× and 1.7× they need low HP so the 12 s feels tense, not slow.

**Effort:** M, inside the Boss 3 build. **Touches:** boss AI (not built), the equipment layer from #24, effects. **Conflicts:** none once A is dropped.

### P5. Three reusable interactive props: bells, braziers, water

**Summary:**
- **Bells:** hitting a bell (or a Crescent shot from 6 m) sends a 5 m chime that interrupts channels and stuns 1.5 s.
- **Braziers:** lit with a finisher or skill, they give a 4 m warm pool for 20 s: the guard meter refills twice as fast, Shades take damage, and burn and slow won't stick.
- **Water:** shallow water makes Slam and Whirlwind 30% wider.

**Verdict: later (Phase 6).**
- **Braziers:** build them first, and only as Boss 2's set piece (see P6). That is one prop with one contained use, which earns its place.
- **Bells:** adopt with changes once Crescent and statuses exist. Bosses take D55's 0.3 s stagger instead of a stun.
- **Water:** reject for Chapter 1. An invisible +30% radius is hard to read from the fixed 9.4 m camera, and a water shader is a cost on Low.

**Changes:**
- **Pick one extra source of guard refill.** It is the brazier, OD-4's Bell Call or Gold Seam, not all three.
- **"0 credits" only holds if the props are modelled by hand in Blender.**

**Effort:** M per prop, with effects and placement. **Touches:** level scenes (Phases 5 and 6), statuses (Phase 3), skills (Phase 3). **Conflicts:** D55 (boss stun).

### P6. Pack chemistry and three boss set pieces

**Pack chemistry:**
- **Summoner tether and chain pop: adopt (Phase 3, with the summoner).** It gives packs a clear target order. Minions give no EXP (D50), so the pop can't be farmed. S to M.
- **Slow orb you can bat back: later.** It needs projectile reflection in the hitbox system, and it overlaps blocking. Revisit after caster bolts ship.
- **Ambush crit: adopt with changes (Phase 3).** The first hit during the cultist's built-in 0.45 s notice pause (`monster_notice_time`) is a guaranteed crit with a stagger. Elites (D58) still take a stagger only from finishers and skills. S. This rewards D22's bowing cultists directly.

**Boss set pieces:** adopt as the brief for the boss builds (Phases 3, 5 and 6). L in total, but that is the boss work anyway: bosses aren't built yet beyond the Phase 3 test.
- **Boss 1 (Bell Warden):** burn on the red slam (OD-8) and a creeping tide ring at 50%. Mind the burn damage (§2, OD-8).
- **Boss 2 (Lantern Priest / Abbot):** four braziers he snuffs every 20 s while the hero relights them, solo. This is a strong answer to "why no Shiori".
- **Boss 3 (Many-Masked):** three mask phases, including P4B.

**Conflicts:** D27 and D29 (boss names, settled by OD-7), D53 and D54 (timings and the 3.5 m slam stay), D55.

### P7. Living-world rituals: ledger UI, evolving hub, Unwritten Stones, scarf dyes

**Summary:**
- One paper "Haru's Ledger" overlay holds the quest log, bestiary and Leaf archive.
- A 3 s shrine-restore ritual.
- The hub visibly warms with each shrine.
- Nine hidden "Unwritten Stones" give glyphs and lore.
- Scarf dyes are sold at Haru's shop.

**Verdicts:**
- **Ledger UI: adopt with changes (Phase 5 or 7).** Make it the look of the quest log and of D31's Leaf archive and bestiary, keeping separate tabs. Ship a plain log first in Phase 5 and the ledger look in Phase 7. M.
- **Shrine ritual and evolving hub: adopt (Phases 5 and 6).** It reuses lights and particles, S to M, and pays off "restoring a shrine is a pure reward".
- **Unwritten Stones: later.** It is content cost in Phase 6. They could merge with P1's optional readable slabs. Rewards stay knowledge-only (D31).
- **Scarf dyes: later, and only with a decision.** D7 says fashion comes only from quests and bosses, and D59 lists four fashion items. Dyes sold in a shop need Lior to change both. Technically they are S: #25's repaint tools already isolate the scarf region, so a dye is a texture variant or a hue shift on that mask.

**Touches:** quest log, archive and bestiary UI (Phase 5), the hub scene, data, audio.

## 2. Open decisions in `quest_rework.md`

| OD | Recommendation | Notes |
| --- | --- | --- |
| OD-1, sword in story quest 2 or 3 | **A: quest 2 (about 22 min)** | D82 is Lior's own decision and says "third quest, about 30 minutes", so it needs his explicit yes. Low risk: D91's grant call doesn't care which quest calls it. Twenty-odd minutes of fists is enough to teach the punch combo, the roll and, since #24, the bare-fist block. |
| OD-2, how much of the aunt Chapter 1 reveals | **A: who she was, never who killed her** | Matches D21 (adopted canon) and fixes the weak motivation. Watch Story 8: "her cottage, fled the island with a baby" means the hero was born here and raised elsewhere. That only works if a world beyond the island exists (Q3). |
| OD-3, rewards for `a1_06` and `a1_08` | **A: consumable bundles** | Needs no new item systems and keeps Haru's helmet and chest worth buying (D88). Dyes (P7) aren't a fit until D7 changes. |
| OD-4, Bell Call level and use | **A with a change: level 7, a pull that also interrupts casters and summoners winding up within 10 m** | Fills the empty level 7. Drop "refills 50% guard meter": keep guard refill to one source (see P5). Pure pull plus interrupt still works as a tank taunt for later MMO play (D69). |
| OD-5, world-object quest givers | **A** | Small schema change with a large pacing gain, and it keeps puzzles from being spoiled. Build it in task Q2 and Q4. Replace the `sword_earned`/`shield_earned` flags with D91's `Game.grant_item` and the equipment state; keep flags only for shrines and areas. |
| OD-6, Shiori after Tide Cave | **A with a change** | The design doc says she is bound to the Tide Cave shrine, so explain it: she speaks through the restored shrine network as a silent echo, can't fight and can't leave. One line per Leaf, no healing. Uses the existing model. |
| OD-7, renaming scope | **A, two exceptions** | Do the full display-name pass, with stable IDs. Keep the potions as Small, Medium and Large: plain names read fastest in combat. The hero's title is Q4. Use "Lantern Priest" for Boss 2 (D27 called it the Lantern-Bearer Abbot). |
| OD-8, burn in Tide Cave | **A, narrowed: burn only on Bell Warden's red slam, at 2% per second** | Red is raw corruption (D24) and violet is shrine craft that can be blocked, so burn on a blockable violet caster bolt muddies the colour rule. It would also raise "does a blocked bolt burn?" (under D89 it shouldn't). At the spec's 3% per second, one slam (22) plus burn (about 9) takes about 40% of a level-4 hero's ~75 HP, against the doc's 30% target. At 2% per second it is about 37%, or 30% if Shiori cleanses it early. Check it in `balance_model.py`. |
| OD-9, 24 side quests or fewer | **A: keep 24** | D30 already says this. Its fallback is **16**; OD-9 says 18. Pick one fallback number (16 keeps the D30 wording). |

**Fixes `quest_rework.md` needs whatever the ODs decide:**
- **Bring §0.1, §4.2 and task Q3 in line with D91.** The bare-fist block and its guard meter exist from minute 1. The shield adds the buckler, +4 Defense (D90), +1 max HP (D5) and Shield Counter (D83); it no longer unlocks blocking. Most of task Q3 is done by #24. What's left: quest steps call `Game.grant_item`, and the shop and loot filters (D64, D66) read owned or equipped items instead of flags.
- **Update D25's note "quest 3 teaches dodging bolts, not blocking them".** It still holds as a teaching beat, but the player can now block bolts bare-fisted. Say so in the text, or have the caster's bolt in that quest be red.
- **Use the names from the OD-7 pass.** "Driftwood Short-Blade" and similar names should match it.

## 3. Questions only Lior can answer

Each has two options and my pick.

**Q1. Who are the masked cultists?**
- **A:** islanders who gave up their names to hide and emptied out. A small named inner circle steals names to keep their own, and they killed the aunt (D16).
- **B:** as written now, willing followers possessed by the evil.
- **Pick A.** It ties the masks, rituals and Haru together, keeps a real culprit, and turns fights into release, not slaughter.

**Q2. How much of that truth does Chapter 1 show?**
- **A:** hints only. The white leaf on death, rare whispers after Leaf 1, and one Haru line late in Area 3. The plain reveal comes in Chapter 2.
- **B:** state it at the Chapter 1 finale (Leaf 3).
- **Pick A.** Chapter 1 already reveals the aunt (OD-2), and one big reveal per chapter lands harder.

**Q3. What is beyond the island?** The design doc says the island "turns out to be Japan, the only place left after something hit the Earth". The quest rework has the aunt raising him elsewhere, a "next island" hook for Chapter 2, and drops the Japan line (OD-7).
- **A:** a wider, fading world still exists: other islands, and the aunt's house across the water. Drop "turns out to be Japan".
- **B:** keep "this island is Japan and the last place left". The aunt's house is elsewhere on the same land, and Chapter 2 goes inland.
- **Pick A.** D15 (passage by boat) and the quest rework already assume it, and it keeps the setting folklore-Japanese without a geography twist to defend.

**Q4. What is the hero called?**
- **A:** "The Ward" (still player-named). It doubles with Shiori's line, "your ward will hold it".
- **B:** keep "The Knight" (Human faction, Knight class).
- **Pick A.** "Knight of the Human faction" is the loudest East/West clash left, and the bare-handed opening already contradicts it.

**Q5. What about the bosses' realistic 1:5 proportions next to the chibi cast?**
- **A:** make it deliberate horror. Keep the meshes and add Shiori's line about keepers the hunger has "stretched".
- **B:** re-proportion the bosses as chunky chibi giants, which costs Blender time or credits and a re-rig check.
- **Pick A for Chapter 1.** It costs nothing, the bosses are already rigged, and it suits "eerie and grieving".

**Q6. Who was the Bell Warden?**
- **A:** the Tide Cave keeper who served beside Shiori. She watches the fight and says one line after it.
- **B:** an anonymous corrupted vessel; Shiori's grief waits for later.
- **Pick A, with restraint.** One line, no cutscene. It makes the first boss personal and gives OD-6's shrine echoes a reason.

**Q7. Which way does Old Haru's arc go?**
- **A:** the ledger is his defence against forgetting his own name. His dry jokes thin out and turn sad by Area 3.
- **B:** Haru stays the dry comic anchor throughout, and the sadness lives only in the Leaves.
- **Pick A.** It is the design doc's "humour goes quiet when the Leaves turn dark", given a person.

**Q8. Should the script mechanic (P1) be the game's signature?**
- **A:** yes. Names, plaques, boss bars and Haru's speech, under the "never blank what you need to act on" rule.
- **B:** keep it small, plaques and Leaves only.
- **Pick A.** It is the one idea here no other action RPG has, and it costs text, not models.

## 4. Proposed change list

### Docs and decisions to update now (no code)

1. **Record Lior's answers.** Q1 to Q8 and OD-1 to OD-9 go in as D-entries in `AntigravityInbox/04_decisions.md`, after #24's D91 lands.
2. **`docs/Hakuyo-game-design.md`** (untracked in the main folder, edit only with Lior's say-so). Bring it up to D14–D91 and #25:
   - premise (L56) per Q3 and Q4
   - the hero's look (L85: ivory surcoat, indigo trim, tan belt and strap, crimson scarf)
   - the cult entry per Q1
   - Block: the bare-fist block (D91)
   - Respawn: death penalty 5% (D86)
   - Coins: walk-over pickup (D88)
   - Skills: Crescent with the sword (D83), Ground Slam at level 6 (D86), Bell Call per OD-4
   - Bosses: clear EXP 975 / 1,300 / 1,550 (D86) and names (D27, D29, OD-7)
   - the healer's name, Shiori (D23)
   - area names (D28)
   - the "Open questions" list, most of which D14 to D80 answered
3. **`quest_rework.md`:** the D91 fixes in §2, plus one side-quest fallback number (OD-9).
4. **Feedback to Antigravity on §8, through `AntigravityInbox/`** (its own file stays untouched): P4A rejected, water rejected, Gold Seam on hold, dyes need a D7 change.
5. **A writing rule from today:** tag erasable words in dialogue and plaque data (P1), so Phase 5 and 6 text needn't be redone.

### Phase 2 balance (data tables and `balance_model.py`)

1. **Burn on the Bell Warden's red slam at 2% per second for 4 s (OD-8).** Re-check slam plus burn against level-4 HP, with and without Shiori's cleanse. It is about 37% uncleansed, against the doc's 30% target for the slam alone; trim the slam itself if that is too much.
2. **Bell Call to level 7 with the caster interrupt (OD-4).**
3. **The OD-7 display renames** in `items.json`, `skills.json`, `monsters.json` and `bosses.json` (IDs unchanged).
4. **Gilded passives only on the third mend (P3).** Add them to the affix data as a separate passive table; the rim keeps D89's 0.5 s break stagger unless Lior changes it.
5. **The ambush-opener crit as a tuning value (P6).**
6. **Boss 3 fist-phase targets sized for 0.7× to 1.7× punches (P4B).**

### Phase 3 builds (combat depth)

1. **The summoner's visible tether** to its Shades, with a chain pop when it dies (with plan row 11).
2. **The ambush crit** during the cultist's notice pause.
3. **The white leaf on cultist death (P2),** added to the existing death dissolve. This one is S and could even go in the Phase 2 look pass.
4. **Burn as part of statuses (row 13),** so Boss 1's slam can use it.
5. **The boss test (row 15)** built against the Boss 1 brief (P6): violet swipes, the unblockable red slam, the 50% tide ring.

### Later

- **Phase 4:** Kintsugi with the third-mend passives.
- **Phase 5:** the dialogue box with the P1 script filter and tier save; the plain quest log; world-object givers and the quest manager (Q2, Q4, OD-5); Shiori's shrine echoes (OD-6); the shrine-restore ritual and the evolving hub begin.
- **Phase 6:**
  - Boss 2 with braziers, the first and only prop at first
  - Boss 3 with the fist phase (P4B)
  - bells, once Crescent and statuses exist
  - the Unwritten Stones, possibly folded into P1's slabs
  - evolving hub stages 2 and 3
- **Phase 7:** the ledger look for the log, archive and bestiary (P7).
- **After a Shield Counter playtest:** Gold Seam, only as a Shield Counter upgrade.
- **Only with a D7 change:** scarf dyes as a shop coin sink.
- **Rejected:** P4A (faster sheathed run) and water amplification.
