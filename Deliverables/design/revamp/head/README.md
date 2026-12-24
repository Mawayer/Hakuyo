# The hero's new head: waiting for Lior

Plan part B2 (D194). `stills.jpg` is the second board Lior approves, with the four changes he asked for on the first one. It shows both cameras next to the drawing, the first board and today's head. **Nothing in the game has changed yet.**

| Lior's change | What was done | Measured |
|---|---|---|
| 1. Chin: a soft point | The lower face narrows toward the chin; the neck keeps its width | Half width 16 / 28 / 40 mm above the chin: 94 / 108 / 122 before, 52 / 72 / 89 now, 46 / 71 / 88 in the drawing |
| 2. Hair: silver-white | Neutral hair paint, plus a more neutral shade and sun on the hair (`source/silver_hair.patch`) | Shaded hair (144,149,201) before, (173,179,194) now; color strength 0.28 before, 0.11 now |
| 3. Hair: spikier, side strands | Pointed locks over the model's own hair: crown, fringe, sides, back (`source/locks.py`) | 1,023 more triangles |
| 4. Eyes: bigger, brighter, higher | 18% taller, 10% wider, 13 mm higher; whiter whites, brighter iris, bigger glint | Iris on screen: 23% more from the front, 18% more from the isometric angle |

PR 106's shade fix was already in the first board. It could not take the lavender out alone, because the hair paint itself was blue.

- **From pack 45's test model:** the hair under the locks and the shape of the face, for 0 credits. The eyes are the approved drawing's own; the skin, nose, mouth and brows are painted.
- **The rest of him:** today's body, 24 bones and clips. 10,985 triangles in all (limit 12,000), one 1024 px texture.
- **To do after his yes:** apply the shader patch and update the hair color check in `tools/view_check.gd`; widen the two Duelist headbands (they sink into the hair); hide the few hair tips that poke through the two helmets; film every clip and check the neck; redraw the HUD portrait; run `tools/hero_rebuild/tails.py` on the new model; move the script to `tools/hero_rebuild/`.

`python source/build10.py <name>` builds the candidate again (numpy and Pillow); set `HERO` to an untouched `hero.glb` if the one in the game was swapped. `source/stills.gd` and `source/hats.gd` took the pictures.
