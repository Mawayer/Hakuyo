# Hakuyō Reborn

A separate game built from the same world: one small island in the sky, three callings, and a storm that brings a
world boss to the summit. It shares nothing with the current game at run time. It has its own project, its own save
file (`HakuyoReborn` in Godot's user data) and its own launcher.

| To play | Double-click, in the folder above this one |
|---|---|
| Hakuyō Reborn | `run_reborn.bat` (the first start prepares the art, about a minute) |
| The current game, unchanged | `run_game.bat` |

Both use the shared Godot lock, so close one before you start the other.

## Keys

| Key | Does |
|---|---|
| WASD, mouse | Run and look. Out of a fight you pick up speed by yourself |
| Space | Jump, and once more in the air. Hold it to glide. In a wind column it carries you up |
| Left button | Strike. In the air: plunge, harder from higher up |
| Right button | Duelist: Passing Cut. Guardian: raise the shield. Spirit Caller: Spirit Lance |
| Q, E, R | Skills, from levels 2, 3 and 4. R needs full spirit |
| Shift | Dash. Slip a blow at the last moment and time slows |
| F | Catch a sky lantern, talk |
| Tab, 1, G | Lock on, eat a dumpling, wear the better thing you just found |
| I, M, K, Esc | Bag, map (click a shrine to travel), skills, menu |

The other adventurers and your party are **played by the game, not by people**. Their name plates say `AI`, and the
menu can turn them off.

## For whoever works on it

- `scripts/core/game.gd` is the rules, `scripts/core/data.gd` all numbers, `scripts/world/world.gd` the ground.
- `tools/bake_world.py` rebuilds the island (`data/`, `tex/`), `tools/make_icons.py` the Spirit Caller's icons.
- `scripts/core/check.gd` plays the game by script. After `'--'`: `--check=rules` and `--check=story`
  (`--as=guardian`, `--as=caller`) need no window (`--headless --fixed-fps 24`); `--check=keys` presses real keys and
  needs one; `--bench` times frames; `--film` plays a short film for `--write-movie`.
- Run it only through `tools/play.ps1`, which waits for the shared lock.
