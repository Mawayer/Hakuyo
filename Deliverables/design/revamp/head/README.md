# The hero's new head: waiting for Lior

Plan part B2 (D194). `stills.jpg` is the seventh board, in both cameras, next to the drawing, the sixth board and today's head. **Nothing in the game has changed yet.**

| Asked for | What was done | Measured |
|---|---|---|
| No hair standing straight out at the sides (sixth board) | The model's own two side tufts are laid back on the hair's round (`settle`), and the locks at the sides and back end lower and closer in. Their tips stay pointed, lean out a little and hang down | The widest tuft stands 21 mm past the hair's round, seen from the front and from above (was 37 to 43 mm) |
| The chin chubbier still (fifth board) | The jaw is filled out below the mouth and its tip is rounder. The outline is still fitted as the camera over his shoulder sees it (12 degrees from above), with a fine line round it | Half the jaw's width is 5 to 17 mm more than on the fifth board from the chin's tip to 40 mm above it. That is on purpose 2 to 13 mm fuller than the drawing's turnaround, which the fifth board followed within 5 mm |
| The blush a touch closer to the middle, and softer (fifth board) | Moved in, spread wider, painted a little weaker | Its middle is 92 mm from the middle of the face (was 101; the drawing's is 88 to 95) |
| No bumps from the side (fifth board) | They came from the test model's eyes, which are carved in steps: the face now lies on one smooth surface. The black ticks where cheek meets hair were a small fold whose faces looked inward, and are turned outward. The broken line beside the nose is gone | Steps laid flat: 1.8 mm on average, 14.5 mm at most. Looked at bare, without hair, from 35, 55, 75 and 90 degrees |
| Head a tiny bit bigger | Scale 1.065 (was 1.045) | 2% |
| Mouth less round, with a little depth | Nearly straight, lifted at its ends, fading in the middle, with a soft lip under it | Height of the arc over its width, in the game: 10.8% on the third board, 7% now, 8.1% in the drawing |
| Eyes wider and shorter | Redrawn from the drawing's own eyes | Share of the head's height: about 18.5% on the third board, 15.5% now, 15 to 16% in the drawing. Width over height: 1.2 on the third board, 1.3 to 1.4 now, 1.2 to 1.4 in the drawing |
| Half the black lines in the hair (third board) | Lines start lower on the locks and are thinner; every second lock has only its tip inked | 12.9% of the hair on the second board, 6.0% now |
| Nose like the drawing's profile (third board) | One slope from the bridge to a small raised tip, with its own line | |
| A deeper, rounder back of the head (third board) | The hair is pushed back, the crown domed, the fringe drawn in | About 4 cm deeper at the back than the second board |
| Silver-white hair, pointed locks and side strands (second board) | Neutral paint, plus the shader change in `source/silver_hair.patch`; locks in `source/locks.py` | |

- **From pack 45's test model:** the hair under the locks and the shape of the face, for 0 credits. The eyes are the approved drawing's own; the skin, nose, mouth and brows are painted.
- **The rest of him:** today's body, 24 bones and clips. 11,715 triangles in all (limit 12,000), one 1024 px texture.
- **To do after his yes:** apply the shader patch and update the hair color check in `tools/view_check.gd`; refit the two helmets, the blue hat and the two Duelist headbands (the deeper head comes through their backs); film every clip and check the neck; redraw the HUD portrait; run `tools/hero_rebuild/tails.py` on the new model; move the script to `tools/hero_rebuild/`.

`python source/build10.py <name>` builds the candidate again (numpy and Pillow); set `HERO` to an untouched `hero.glb` if the one in the game was swapped. `source/stills.gd` and `source/hats.gd` took the pictures.
