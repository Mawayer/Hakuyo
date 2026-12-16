# Hakuyō Spin Sweep and Aegis

Make each special easy to recognize from the arena camera. Players should be able to follow the full spin and see what causes the impact when Aegis lands.

## In scope

- Give [Spin Sweep](./media/spin-sweep.gif) a powerful, elegant look. A bright layered trail follows the sword for half a turn, with fine wind streaks and sparks. The hero still completes a full turn. Keep the chibi silhouette and enemy floor warnings visible.
- After a successful block, [Aegis](./media/counter.gif) becomes a shield-led jump. The lower rim hits the ground first. The hero lands low behind it with the shield face still visible. This gives the counter a distinct silhouette from a future Ground Slam.
- Stop Aegis at the first enemy or solid surface ahead, including obstacles that enter the path during the jump. Both the hero and the visible shield must stay on the near side.
- Solid obstacles block damage from both Spin Sweep and Aegis. An enemy behind a wall or pillar takes no damage. Other enemies do not provide cover.
- Review both finished moves at game speed and flag any further revisions worth making.

## Approved Spin Sweep effects

In the [first spin](./media/first-spin.png), the floor ring drew attention away from the sword. Dim it. Gather light along the blade during the wind-up, then let a white-gold edge lead a tapering amber ribbon. Keep the brightest part close to the moving blade. Use small sparks on confirmed hits and let the trail dissolve into embers during recovery.

Use the same effect with and without the shield. Keep the current 1.55 m default radius and timing at 60 fps. Release on frame 11, reach full coverage at 0.536 s, finish damage checks before 0.591 s and end on frame 47. The fading trail deals no extra damage.

## Approved Aegis landing

The [first landing capture](./media/first-counter.png) hides the attacker. Include a visible enemy in the revised shots so the reviewer can judge shield clearance.

Allow up to the current 0.68 m of travel in open space. Check the whole path each movement step and reserve room for the shield. At first contact, end forward travel for the rest of the move. At point blank, jump in place and draw the shield closer so the rim can land beside the leading foot. Keep the shield clear of the head.

Keep the 1.8 s counter window and 5 s cooldown. Take off on frame 7, strike the floor on frame 31 at 60 fps and finish on frame 53. The knees compress after contact. Put the flash at the rim and center the 1.85 m shockwave and damage on the actual landing position. End airborne protection at impact.

## Approved area damage checks

The [preview damage routine](./preview-changes.diff) checks radius and sweep angle. Before recording a hit, check the path from the hero to the enemy's center at attack height. At a corner, an exposed arm alone would not count. Verify which collision layers represent solid scenery. Trim the visible sweep and shockwave at cover so the light matches the area that can deal damage.

Recheck covered enemies while the spin is active. An enemy stepping into the open can still take one hit. Aegis checks once at landing. A blocked hit produces no hit sparks, knockback, hit pause or camera shake.

## Review and handoff

Test both moves with two enemies at the same distance, one exposed and one behind a pillar. Only the exposed enemy should take damage or show a hit flash. Repeat with two exposed enemies in a line. Both should take one hit.

Check Aegis at point blank, with an approaching attacker, against a thin wall and in a corner. Use live collisions and maximum travel as well as defaults. Watch the shield with effects off first. Verify that the rim meets the ground without sinking, passing through the target or hiding behind a flash.

Review both moves at game speed and normal arena zoom with floor warnings visible. Record updated screenshots and clips. Flag any remaining issues in NOTES.md with a file list and test results. Keep the proposal in the Brief 04 delivery folder and gameplay work confined to the isolated test copy. Leave the main game untouched.

## Open questions

Lior approved the full plan, including the timing, corner rule and review checks. See [the review notes](NOTES.md) for results and any remaining limitations.
