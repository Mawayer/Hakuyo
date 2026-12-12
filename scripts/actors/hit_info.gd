class_name HitInfo
extends RefCounted
## One hit event, passed from attacker to target (and to the feel systems).

var attacker: Node3D
var source_pos := Vector3.ZERO
var damage := 0.0
var is_crit := false
var is_finisher := false
var is_counter := false
## Knockback speed (m/s) along knock_dir (XZ).
var knockback := 0.0
var knock_dir := Vector3.ZERO
var stagger := 0.0
var hitstop := 0.0
var shake := 0.0
## &"combo", &"counter", &"skill", &"monster"
var kind := &"combo"
