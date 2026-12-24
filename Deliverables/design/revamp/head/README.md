# The hero's new head: approved

Plan part B2 (D194), in the game since D212. Lior approved it on the seventh board (`stills.jpg`: both cameras, next to the drawing, the sixth board and the old head), after a last look from 24 directions. That look found one black spot at the back, a few faces that showed their inside; 41 faces were turned round and nothing else changed.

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
| Silver-white hair, pointed locks and side strands (second board) | Neutral paint, plus a shader change (`shaders/toon.gdshader`); locks in `tools/hero_rebuild/new_head/locks.py` | |

- **From pack 45's test model:** the hair under the locks and the shape of the face, for 0 credits. The eyes are the approved drawing's own; the skin, nose, mouth and brows are painted.
- **The rest of him:** the same body, 24 bones and clips. 11,715 triangles in all (limit 12,000), one 1024 px texture.
- **Changed with it:** the two helmets, the two Duelist headbands and the blue hat are let out to the new hair; the Duelist's stowed swords sit lower and further from it; armor paint is cleared off the head's part of the texture; the HUD portrait shows his new face; `tools/view_check.gd` checks for silver hair.
- **Checked on all 29 recorded actions:** the neck in the 12 most tilted poses, the scarf's tails and the pike (`tail_check.py`), the held and stowed weapons (`fit_check.py`).

`tools/hero_rebuild/new_head/build.py` builds the head again, byte for byte; its first lines say how. `source/stills.gd` and `source/hats.gd` took the pictures.
