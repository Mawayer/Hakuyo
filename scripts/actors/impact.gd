class_name Impact
## The three strengths a blow of the hero's lands with: how long the game stops, how far the camera is
## pushed and how much it zooms. HitInfo.land_as() picks one, Fx.hit_feel() plays it.

enum { NONE, LIGHT, HEAVY, EXPLOSIVE }

## Real seconds the game is stopped for. The picture stands still a frame longer: at 60 Hz that shows as
## 50, 83 and 117 ms.
const STOP: Array[float] = [0.0, 0.025, 0.065, 0.095]
## An explosive blow that kills still stops the game (67 ms on screen). Any other kill stops nothing.
const KILL_STOP := 0.045
## The camera's push along the blow, in pixels of a 1080-line screen: the same in both cameras.
const PUSH: Array[float] = [0.0, 3.5, 9.0, 18.0]
## Seconds until it is back.
const PUSH_TIME: Array[float] = [0.0, 0.14, 0.22, 0.32]
## How much larger everything gets for a moment.
const ZOOM: Array[float] = [0.0, 0.0, 0.035, 0.05]
const CRIT_ZOOM := 0.015
