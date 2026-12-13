class_name HitInfo
extends RefCounted
## One hit event, passed from attacker to target (and to the feel systems).

var attacker: Node3D
var source_pos := Vector3.ZERO
var damage := 0.0
var is_crit := false
var is_finisher := false
## Knockback speed (m/s) along knock_dir (XZ).
var knockback := 0.0
var knock_dir := Vector3.ZERO
var stagger := 0.0
var hitstop := 0.0
var shake := 0.0
## &"combo", &"monster"
var kind := &"combo"
## Where the blade / hand touched the body (world), for sparks. ZERO = unknown.
var contact := Vector3.ZERO
## True when the attack touched the raised shield (it is blocked), not the body.
var on_shield := false
