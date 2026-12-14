class_name HitInfo
extends RefCounted
## One hit event, passed from attacker to target (and to the feel systems).

var attacker: Node3D
var source_pos := Vector3.ZERO
## The attacker's damage, before crit, defense and block. Attackers set this.
var raw_damage := 0.0
## After crit and defense, before the block chip.
var after_defense_damage := 0.0
## HP the target actually loses. Set by resolve(), never by the attacker.
var damage := 0.0
var is_crit := false
## The attacker's Crit Damage, applied when is_crit.
var crit_multiplier := 1.0
var was_blocked := false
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


## Called by the target: fills after_defense_damage, damage and was_blocked from raw_damage.
func resolve(target_def: float, blocked := false, block_chip_mult := 1.0) -> void:
	var r := CombatMath.resolve_damage(raw_damage, is_crit, crit_multiplier, target_def, blocked, block_chip_mult)
	after_defense_damage = r.after_def
	damage = r.final
	was_blocked = blocked


## The numbers of a resolved hit, kept as an actor's last hit taken / dealt.
func snapshot() -> Dictionary:
	return {"raw": raw_damage, "after_def": after_defense_damage, "final": damage,
			"is_crit": is_crit, "was_blocked": was_blocked}
