# 8. Camera and controls

## Two cameras

`V` switches between them and the game remembers the last one used. **Built.** Isometric is the default (D133). **Both stay a player option** (Lior, D174): neither replaces the other, and every map, boss and aim mode must work in both.

| | Isometric (default) | Over the shoulder |
| --- | --- | --- |
| Idea | A painted diorama | TERA-style action view |
| Projection | Orthographic | Perspective, 58° |
| Angle | Pitch −30°, yaw 45°, fixed | Mouse turns it; pitch −52° to +18°, starts at −18° |
| Distance | View height 9.4 m at the widest, 8.27 at the start, 2.0 at the closest (**Built**, D227; 4.0 before) | 4.6 m, from 2.6 to 6.8, plus 1.2 at the boss |
| Boss arena | The player's own zoom, wider when the fight needs it, up to 14.8 m (**Built**, D205; always 14.8 before) | – |
| Zoom step | 12% | 0.5 m |
| Move | Relative to the screen | Relative to the view |
| Alt, held | Turns the view round the hero (**Built**, D227) | The same |
| In a fight he faces | The pointer, as he walks (**Built**, D227) | The crosshair |
| Skills go to | The cursor | The crosshair |
| Shake and push | At most 42 pixels of a 1080-line screen (**Built**, D201) | The same |

- Over the shoulder, the hero sits slightly to one side and fades when the camera gets within 1.5 m.
- Scenery pushes the camera in. The arena's invisible walls no longer do.
- On the Dusk Coast the haze over the shoulder closes at 30 m, so the next thing on the road shows. It was 25.5 m (**Built**, D218).
- After a journey by lantern, either camera is there with the hero at once instead of crossing the island to him (**Built**, D219).
- In the isometric view, trees, roofs and rocks open in a circle around the hero. He is never hidden for over half a second on the road (**Built**, D218).
- Every map and boss must read and play in both views (D174).

### Looking around

**Built** (D227). Hold Alt and the mouse turns the camera round the hero, in both views. It is a look and nothing else: he walks, aims and guards the way he did before, and the view swings back in about half a second when the key is let go. The cursor stays taken; the isometric one returns to where it was.

- The isometric view turns all the way round and tips from 15° to 80°. Over the shoulder, up and down stop where they always do.
- In the Warden's fight the view turns round the hero instead of the middle of the fight, for as long as Alt is held.

### The Warden's fight, isometric

**Built** (D205). The view frames the two fighters instead of the whole floor.

![The Warden's fight at the same moment, before and after: the whole floor, then the two fighters.](img/warden-view.jpg)

| Of the screen's height | Before | Now, up to about 8 m apart | 9 m apart, one above the other |
| --- | --- | --- | --- |
| The Warden | 14% | 25% | 22% |
| The hero | 7% | 13% | 11% |

- It is the player's own zoom, and opens further only when the fight needs the room. These figures are for the start zoom, 8.27 m.
- Always in it: both fighters, clear of the HUD, and a circle as wide as the red slam around the Warden, so the view doesn't jump when he starts a blow.
- While he winds up to toll, it opens toward the west bell, where the echo will land.
- Scrolling out still shows the whole floor.

### In a fight, over the shoulder

**Built** (D197, D204). The camera steps back so the hero hides less of his enemy, and returns when the fight ends.

![The quiet view and the fight view, with the same cultist 1.5 m away winding up. Behind the hero, the cultist's outline shows through him.](img/fight-view.jpg)

| | Quiet | In a fight |
| --- | --- | --- |
| Back | 4.6 m, or the player's own zoom | 5.8 m, or further if the player's zoom is |
| Height it turns about | 1.15 m | 1.6 m, less under a low ceiling |
| Aside | 0.32 m | 0.8 m |
| The hero hides, of an enemy 1.5 m / 3 m ahead | 66% / 15% | 35% / 0% |
| He faces | The way he walks | The crosshair, whichever way he walks |

- It starts and ends with the combat stance: 0.7 s to ease in, 1.4 s to ease out. The mouse keeps the angle the whole time.
- Scrolling in a fight sets the fight view's own distance, and the game remembers it.
- **An enemy winding up behind the hero shows his outline through him**, in his warning's colour. Never through a wall, another enemy or in the isometric view. If several are hidden, the first to wind up shows.
- The switch is "Step back in fights", on the pause card's settings page. It turns off only the camera's move.

### In a talk

**Built** (D213). Every talk has one framed shot, the same from both cameras: the speaker's face, the hero beside them, and nothing in front.

![Talking to Haru over the shoulder, before and after: his back to an empty square, then both of them. Below, Shiori, Daikichi from behind his stall, and a statue.](img/talk-view.jpg)

| | |
| --- | --- |
| Lens | 28°, looking down 9° |
| Where it stands | About 36° beside the way the speaker looks, so both eyes show |
| The two of them | In the left 58% of the screen, above the talk box; the answers are to their right |
| With a statue, a lantern or the eave | Far enough round to see the hero's own face too, where it can |
| From over the shoulder | It glides there in 0.55 s, and back |
| From the isometric view, or when it would turn more than 70° | It cuts there and settles in |

- It tries 29 places round the speaker and takes the one where no net, banner, stall or wall hides a face.
- The hero turns to whoever he talks to, and they turn to him. Someone behind a work table turns only the head.
- The HP frame, the skill belt, the key hints and the name plates step aside until the talk ends.
- The player's own camera, zoom and angle come back after it. `V` and the wheel do nothing during a talk.

## Aim modes

`F10` cycles them in the isometric view. Over the shoulder, skills go to the crosshair and `F10` only says so; D174 asks every aim mode to work in both views, which is **Planned**.

| Mode | Basic attacks | Skills |
| --- | --- | --- |
| **Hybrid** (default) | The way the hero faces, which is the pointer while he walks in a fight | To the cursor |
| WASD only | The way the hero faces | The way the hero faces |
| Full mouse | To the cursor | To the cursor |

The Guardian's shield follows the mouse in every mode.

**Facing in a fight** (**Built**, D227): while he walks in the combat stance, the hero watches the pointer, or over the shoulder the crosshair. He steps sideways and backward with the same leg work in both views, and basic attacks go where he looks. Out of a fight he faces the way he runs. "Face the pointer in fights" on the settings page turns it off; the WASD-only mode never does it.

## Player keys

Keys are bound by physical position, so they work on any layout, Hebrew included. These are the first keys; the player can move them (below).

| Key | Action | Status |
| --- | --- | --- |
| W A S D or arrows | Move | Built |
| Left mouse | Basic attack | Built |
| Right mouse | Wanderer: Roll. Guardian: Guard. Duelist: Dash | Built |
| Wheel click | Guardian: Step Back. Duelist: Leaping Slash | Built |
| **Space** | **Combo button:** casts the skill lit up on the skill bar | Built (D171) |
| X | Guardian: Shield Bash | Built (D171) |
| Q, R | Class skills | Built |
| **C** | The rush skills: Breakthrough, Passing Cut | **Built** (D207; they were on E) |
| E | Empty, kept for a skill to come | **Built** (D207) |
| V | Change camera | Built |
| Alt (hold) | Look around the hero with the mouse, in both views | **Built** (D227); it used to free the cursor |
| Wheel scroll, `=` / `-` | Zoom | Built |
| Z or mouse side button (hold) | Over the shoulder: turn the view while a panel is open | Built; the key was C (D207) |
| Esc | Pause, and the only key that frees the cursor outside a window. **Save & Quit** is a button on the pause card (D169), and so is the way between the arena and the story (D190) | Built |
| Esc, then **Settings** | The settings page: a **Music** slider (**Built**, D220) and a **Camera shake** slider, each from 0 to 100%. The second is for the push, shake and zoom of every hit. The game remembers it. Esc or Back returns to the pause card | Built (D201) |
| Enter or F5 | Restart after dying | Built |
| H | Show all controls | Built |
| **K** | **Skill window**. It frees the cursor in both cameras; the game runs on behind it | Built (D154) |
| Shift | Quickening: faster attacks (Guardian, Duelist) | Built (D155) |
| **M** | The island's map. Click a burning lantern to travel there, or a quest's mark to follow it. Esc or M closes it | Built (D219) |
| **F** | Talk and use; hold it for a chest or a way out | Built (D186). Gathering not built |
| **G** | Drink a potion. Over a potion in the inventory: keep that one on the key | Built (D178) |
| **I** | **Inventory**, gear and looks. The game runs on behind it, in both cameras | Built (D176) |
| **J** | Quest log, with the papers you found | Built (D186) |

`G` and `X` are used by the arena's spawner, but only while that panel is open. Opening one of the inventory, quest log, map, shop or shrine screens closes the others, frees the cursor and stops clicks from attacking. Esc closes it before it pauses.

### The Controls screen

**Built** (D227). Esc, Settings, **Controls** lists 27 actions in three columns, each with its key. Click one, then press a key or a mouse button. The game remembers it.

- If something the same class uses is on that key, the two change places, so no action is ever left without a key. The page says what moved.
- Two classes may use one key for different skills, as the right button already is.
- Esc, H, the F keys and the wheel's scroll stay as they are. **Reset all** puts everything back.
- The skill bar, key hints, skill window and H list show the new keys. In the arena, a key the player gave to an action no longer works as an arena shortcut (1 to 3, T, B, N).

## The changes agreed on Dec 24

All **Built**: closer zoom, Alt to look around, the cursor free only in a window or with Esc, F to talk (D186), the Controls screen, and facing the pointer in a fight (D227). Esc closes the open window first; with nothing open it opens the pause card, with Save & Quit, the way between the arena and the story, and Settings.

## Arena and test keys

| Key | Action |
| --- | --- |
| 1 / 2 / 3 | Wanderer / Guardian / Duelist |
| T | Monster spawner. While it's open: 1 to 4 pick a type, `,` and `.` set the count, G spawns, B spawns the mix, X clears |
| B | Bell Warden |
| N | Shiori |
| F1 | Movement Lab: tune movement and combat live |
| F2 | Show hitboxes |
| F3 | Stats panel with live sliders, and the combo hint on or off. Also the arena level, skill locks by level (Built, D172) and a Tier 0 to 3 gear switch (Built, D170) |
| F4 | Low or Medium quality |
| F6 | Reload tuning |
| F7 | Passive monster |
| F8 | God mode |
| F9 | Respawn the monster |
| F11 / F12 | Fullscreen / screenshot |
| `[` / `]` | Move speed down / up |

## Starting the game

Run `run_game.bat` for the arena or `run_story.bat` for the story. Options go after `--`, for example `run_game.bat -- --boss --shiori`.

| Option | Effect |
| --- | --- |
| `--boss`, `--boss-hp=N` | Start at the Bell Warden |
| `--shiori` | Start with Shiori |
| `--pike` | Start as the Guardian |
| `--tera-cam` | Start over the shoulder |
| `--low` | Low quality |
| `--mouse-aim` | Full mouse aim |
| `--debug` | Hitboxes on |
