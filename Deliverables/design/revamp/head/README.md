# The hero's new head: waiting for Lior

Plan part B2 (D194). `stills.jpg` is the fifth board, in both cameras, next to the drawing, the fourth board and today's head. **Nothing in the game has changed yet.**

| Asked for | What was done | Measured |
|---|---|---|
| Cheeks and chin a little chubby, like a chibi; the chin small and high, by the drawing's proportions | The jaw has more points, is smoothed round, its cheeks are filled out, and its outline is fitted to the drawing's turnaround as the camera over his shoulder sees it (12 degrees from above). A finer line round it. The fourth board's chin was too pointed | Half the jaw's width is within 5 mm of the drawing's at every height, from the chin's tip to the cheeks (10 to 13 mm too narrow on the fourth board) |
| Head a tiny bit bigger | Scale 1.065 (was 1.045) | 2% |
| Mouth less round, with a little depth | Nearly straight, lifted at its ends, fading in the middle, with a soft lip under it | Height of the arc over its width, in the game: 10.8% on the third board, 7% now, 8.1% in the drawing |
| Eyes wider and shorter | Redrawn from the drawing's own eyes | Share of the head's height: about 18.5% on the third board, 16% now, 15 to 16% in the drawing. Width over height: 1.2 on the third board, 1.3 to 1.4 now, 1.2 to 1.4 in the drawing |
| Half the black lines in the hair (third board) | Lines start lower on the locks and are thinner; every second lock has only its tip inked | 12.9% of the hair on the second board, 6.3% now |
| Nose like the drawing's profile (third board) | One slope from the bridge to a small raised tip, with its own line | |
| A deeper, rounder back of the head (third board) | The hair is pushed back, the crown domed, the fringe drawn in | About 4 cm deeper at the back than the second board |
| Silver-white hair, pointed locks and side strands (second board) | Neutral paint, plus the shader change in `source/silver_hair.patch`; locks in `source/locks.py` | |

- **From pack 45's test model:** the hair under the locks and the shape of the face, for 0 credits. The eyes are the approved drawing's own; the skin, nose, mouth and brows are painted.
- **The rest of him:** today's body, 24 bones and clips. 11,417 triangles in all (limit 12,000), one 1024 px texture.
- **To do after his yes:** apply the shader patch and update the hair color check in `tools/view_check.gd`; refit the two helmets, the blue hat and the two Duelist headbands (the deeper head comes through their backs); film every clip and check the neck; redraw the HUD portrait; run `tools/hero_rebuild/tails.py` on the new model; move the script to `tools/hero_rebuild/`.

`python source/build10.py <name>` builds the candidate again (numpy and Pillow); set `HERO` to an untouched `hero.glb` if the one in the game was swapped. `source/stills.gd` and `source/hats.gd` took the pictures.
