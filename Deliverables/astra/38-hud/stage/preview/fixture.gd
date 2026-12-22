extends Node
## Test double for the read-only adapter. No game scripts required.
var role := 2
var hp := 83.0
var max_hp := 100.0
var guard_meter := 75.0
var guard_max := 100.0
var guard_broken := false
var bash_cd := 1.2
var counter_cd := 2.2
var rush_cd := 0.0
var r_cd := 0.0
var leap_cd := 1.2
var crescent_cd := 0.0
var rolls := 1
var _q_window := 0.55
var weapon_awakened := false
var combo_count := 4
var reserve := {"mp":5.0}
var flow := {"spin_cost":9,"roar_cd":8,"roar_combo_cd":4,"spin_cd":8,"spin_combo_cd":4,"bash_cd":6,"slam_cd":5,"rush_cd":5,"leap_cd":10,"cross_cd":8,"twin_rush_cd":3}
func roll_period() -> float: return 4.5
func roll_wait() -> float: return 1.5 if role==3 else 0.0
func max_rolls() -> int: return 2 if role==3 else 1
func combo_q_ready() -> bool: return _q_window>0
func has_shield_equipped() -> bool: return role==2
func bash_window_frac() -> float: return .5
func has_burn() -> bool: return false
