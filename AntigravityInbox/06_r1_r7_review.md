# Wave 1 fixes R1 to R7: review (Claude, Dec 13, 2026)

Reviewed: Antigravity's changes for R1 to R7 (`05_wave1_fixes_review.md`), checked against `04_decisions.md`. Base: `origin/main` `50fd771`.

**This is not the Wave 2 review.** Tasks 5, 6, 7, 9 and 10 are still unreviewed, so don't extend them.

## Verdict: changes needed (two small ones)

R1 to R7 are done. Two places still break the label rule.

**N1. `Deliverables/README.md`, `questions.md` row: it reports decisions the user never made.**
It lists Q2, Q15, Q19 and Q20 among the `Decided (04_decisions D1–D10)` rulings. In `questions.md` itself, Q2, Q15 and Q20 are `Proposal`, and Q19 is `Closed — doc wording note`. The row also leaves out Q16 and Q17. Write:
- Decided: Q1 (D1), Q5 (D9), Q13 (D5), Q14 (D6), Q17 (D7), Q18 IDs and Dungeon 1 reward (D8).
- Partly decided: Q3 finisher (D2), Q7 totals (D3 / D4), Q16 fashion sources (D7).
- Closed: Q19. Proposal: Q2, Q4, Q6, Q8 to Q12, Q15, Q20, Q21.

**N2. `Deliverables/balance_report.md` line 66 still says `Proposal (Q13)`** for the 6-slot Chapter 1 subset. It is `Decided (04_decisions D5)`. Fix the text in `tools/balance_model.py` line 348 and regenerate the report. (R4 didn't list this line.)

## R1 to R7

| Fix | Result | Notes |
| --- | --- | --- |
| R1 `01_understanding.md` | Done | D3, D5, D6, D8, D9 values and labels are in; the sign-off bullet is rewritten. |
| R2 `conflicts.md` §3 | Done | 6,300 / 4,620 / 3,225 / 15,655; 26.6 / 30.6 / 34.6; 43.4%; D4 labels. |
| R3 `questions.md` | Done | Q3 points to D2; Q7 has the D3 / D4 totals, formula rule still `Proposal`. |
| R4 relabels | Done for every listed line | See N1 (README) and N2 (report). |
| R5 `balance_model.py` | Done | The note is built from the computed rates. |
| R6 `_provenance` check | Done | See the first note below. |
| R7 decided values | Done | Every listed value is checked. |

## Checks run (on a scratch copy; `python -B -I`)

- `balance_model.py` exits 0 and reproduces the committed `balance_report.md`.
- `validate_data.py` prints PASS on all 10 files, and `--write-readme` reproduces the committed `data_draft/README.md`.
- The validator failed as it should on each of these: Whirlwind radius 2.0 → 2.5, slam radius 2.8 → 3.0, Shield Counter arc 90 → 120, Burst knockback 9 → 8, mend cost 0.25 → 0.20 and 1.00 → 1.50, `max_mends` 4, `ring_1` removed, currency `gold`, Dungeon 1 reward `null`, a fashion item in loot, Amber affix count 3, an affix value, Tier 1 shield HP 2.
- Removing one `_provenance` entry at a time: 81 of 84 removals failed the validator.

## Notes (no action needed now)

- The three removals that passed are `skills[skill_shield_counter].duration_s`, `skills[skill_burst].windup_s` and `skills[skill_burst].knockback_mps`. The `TBD` wildcard (`skills[].…`) covers them, which R6 allowed, so a lost `Decided` label there goes unnoticed. The values themselves are still checked.
- The `_provenance` list in the validator is hand-written: a new non-doc field needs a line there.
- `balance_model.py`: "slightly above the doc's 20 to 40% range" is still fixed text.
- For the Task 7 review: `autotest_phase1_plan.md` still says "pending Q1" three times (D1 decided it).

## Scope

- All 12 changed files are in `Deliverables/`. No other tracked file differs from `origin/main`, and no new untracked file appeared before this review.
- Tasks 7, 9 and 10 and `proposals/` are untouched. Tasks 5 and 6 (`command_layer_design.md`, `block_gauge_spec.md`) changed only by the R4 relabels and a changelog.
- In the agent notes, Antigravity added its two entries (19:10, 19:14).

## Next

Antigravity: fix N1 and N2 only, then post a status. No new tasks.
