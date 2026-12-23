# Pack 43: the people of Dusk Coast

Seven townsfolk for Region 1, placed in the 42b map. Open `Walk.bat` to walk among them, or `gallery.html` to look at them.

In the walk: WASD moves, mouse looks, V switches camera, F talks to the nearest person, N jumps to the next one, P changes the preset, Esc quits.

## Decide before integrating

1. **Daikichi's shop.** This pack was asked for a general shopkeeper selling potions and food. D162 says Old Haru's shop is the only one in Region 1 and already has a Supplies tab. Daikichi is therefore built and placed, but what he sells is open. To make him a food stall keeper with no shop, change `role` and `line` for `daikichi` in `npcs.json`; nothing else depends on it.
2. **A seventh spot.** 42b has six NPC spots. Daikichi stands at (95.6, 1.5, -32.8), 6.7 m from Haru.
3. **Shiori's look.** She follows the approved pack 17 design and the bible (white hood, black hair, teal skirt). The follower in the game today has grey hair and a red skirt.
4. **Shiori's spot.** She stands 1.1 m from N6, at the back edge of the seal, so the player steps onto the seal to talk. On N6 itself, 42b's flag hid the Easy lantern from the top-down camera.

## What is in the pack

| Path | What |
|---|---|
| `stage/npcs/<id>.glb` | Character: near mesh, `_far` mesh, 24 bones, 4 clips |
| `stage/npcs/<id>_set.glb` | Set piece (forge, stall, net frame, skiff, washing line, lookout post, two lanterns) |
| `stage/npcs/tex/` | One 1024 texture per character, one small shared palette for all set pieces |
| `stage/npcs/npcs.json` | Name, role, height, position, yaw, role clip, solid boxes, glows, demo line |
| `stage/npcs/npc.gd`, `npcs.gd`, `npc_tags.gd` | One person, the whole cast, and the labels |
| `markers.csv` | 42b's six spots with the position and yaw used here, plus N7 |
| `source/` | The build: `atlas.py`, `build.py`, `setonly.py`, `people.py` (poses), `sets.py` (props) |

Clips: `idle`, `talk`, `greet`, and one role clip each: `hammer`, `arrange`, `mend_net`, `mallet`, `laundry`, `signal`, `open_gate`.

## How to integrate

1. Copy `stage/npcs/` to the project as `res://npcs/`, including the `.import` and `.uid` files. Everything it loads is in that folder. It also needs the game's `Game` autoload (quality setting), pack 38's `HudKit` class (label style) and the global shader values `sun_direction`, `sun_color` and `shade_color`.
2. Add one `R1Npcs` node to the region scene.
3. Behind the loading card, `await npcs.warm()`. Without it the first townsperson on screen freezes the game for about a second. It needs an active camera and moves everyone in front of it for three frames. `display()` does nothing until it is done.
4. Each frame call `npcs.display(player_position)`. It shows people within 25 m, picks the near or far mesh, and sets `npcs.nearest` to the person F would reach.
5. On F, call `npcs.talk(false)` and open the real dialogue or shop screen. The person keeps talking until you call `npcs.stop_talk()`, so call that when the screen closes. Walking more than 5 m away also ends it. `talk_started(id)` and `talk_ended(id)` fire each time. `npcs.talk()` without `false` shows the demo speech panel, which closes itself.
6. Turn off 42b's own `r1_npc` residents. In this stage that is `old_cast = false` in `residents.gd`.
7. Haru's hammer lands at 0.55 s and 1.25 s, Ren's mallet at 0.49 s and 1.14 s (`hits` in the JSON). Hook the sounds there.

The plan proposes `res://data/npcs.json` with `npc_id, name, model, portrait, pos, yaw, shop_id, dungeon_gate_id, quest_ids[], idle_lines[]`. The fields here map onto `name`, `pos`, `yaw` and `idle_lines`. There are no portraits.

## Behaviour

- They work most of the time and rest every third turn. They greet the hero at 4.6 m (again after 25 s away), then go back to work and glance up. Beside the hero, rest and work alternate.
- F works within 2.4 m. Sachi, Yuzu, Issei and Shiori also turn their body to the hero. Haru, Daikichi and Ren stay at their work table.
- Only the closest person, within 6 m, uses the full model and has the outline on Medium and High. Everyone else uses the light model. The set pieces have no outline, like 42b's own props.
- Names fade behind buildings, and other names step back while the F marker is up. Names and roles are painted into one texture at start, so a name or role changed while playing does not show until the scene reloads.

## Cost

Integrated GPU (Intel UHD), 1080p window, no FPS cap, against 42b with its own residents. Full tables are in `gallery.html`.

| Measured | Top-down | Behind hero | Limit |
|---|---|---|---|
| Primitives added, worst view, Low | 4,716 | 5,448 | 8,000 |
| Primitives added, worst view, High | 6,279 | 6,938 | 8,000 |
| FPS on the road, Low | 150.8 to 148.1 (-1.8%) | 153.7 to 151.4 (-1.5%) | -5% |
| FPS where townsfolk are on screen, Low | 137.4 to 132.7 (-3.4%) | 146.0 to 140.3 (-3.9%) | |
| FPS on the road, High | -1.0% | -0.7% | |
| FPS standing 2 m from someone, Low | -2.5% to -6.8% | -2.4% to -6.1% | |

- The road passes 9 m or more from everyone, so the standing test is the honest worst case. Beside Daikichi it goes past 5% in both cameras (42b has nobody there), and beside Issei behind the hero.
- Against an empty map, the townsfolk cost about 11% top-down and 7% behind the hero where they are on screen.
- To save more, lower `SHOW` in `npcs.gd` from 25 m. 42b shows its own residents within 15 m.

## What the critique found

A fresh sub-agent reviewed the look, the clips, the code and the numbers. Fixed since: Daikichi's bottle jumping above his head and his hands sinking into his belly; Haru's and Ren's tools missing their targets; Issei's arm and Shiori's leaf covering their faces; Ren's chisel wave and loose mesh scraps; work stopping when the hero came close; High going over 8,000 primitives; labels lost over striped cloth; talks ending by themselves; sparks out of step; missing twine; dark flashes and square blotches on cloth; and the missing steps in this guide.

Left as they are:

- Set pieces do not fade when they come between the camera and the hero. 42b's own props do. The stall's posts and awning are the only tall ones.
- Ren's face is one fixed expression, so he frowns through his greeting too.

## Known limits

- Near the pier edge, 42b's own edge walls push the shoulder camera in, so Issei can look very close from the water side.
- The demo lines are placeholders. The bible's quest text should replace them.
- No sound is included.
- This pack was not posted to the agent notes, because `note.ps1` commits and pushes, and this task was not to run git.

