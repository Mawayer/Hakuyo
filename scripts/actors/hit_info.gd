class_name HitInfo
extends RefCounted
## One hit event, passed from attacker to target (and to the feel systems).

var attacker: Node3D
var source_pos := Vector3.ZERO
## The attacker's damage, before crit, defense and block. Attackers set this.
var raw_damage := 0.0
## After crit and defense: what the hit is worth, to HP or to the guard meter.
var after_defense_damage := 0.0
## HP the target actually loses (0 when blocked). Set by resolve(), never by the attacker.
var damage := 0.0
## What a blocked hit takes off the target's guard meter.
var guard_damage := 0.0
## Goes through a raised shield (the boss's red slam): it has to be dodged.
var unblockable := false
## Lands through the short invulnerability after a hit (the red slam): only a block or a dodge stops it.
var pierces_iframes := false
var is_crit := false
## The attacker's Crit Damage, applied when is_crit.
var crit_multiplier := 1.0
var was_blocked := false
var is_finisher := false
## Set by the target: this hit killed it (only an explosive kill stops the game, see Impact).
var killed := false
## Knockback speed (m/s) along knock_dir (XZ).
var knockback := 0.0
var knock_dir := Vector3.ZERO
var stagger := 0.0
var hitstop := 0.0
## Camera shake (0..1) of a blow that isn't the hero's; his have a strength instead.
var shake := 0.0
## Impact.LIGHT, HEAVY or EXPLOSIVE. Set by land_as().
var strength := Impact.NONE
## Which way the camera is pushed, when not along knock_dir (a slam goes down).
var push_dir := Vector3.ZERO
## &"combo", &"monster", or a hero skill (see is_skill)
var kind := &"combo"
## Where the blade / hand touched the body (world), for sparks. ZERO = unknown.
var contact := Vector3.ZERO
## True when the attack touched the raised shield (it is blocked), not the body.
var on_shield := false
## Optional status_burn payload (Tide Cave Rooms 3-5 Casters: 3%/s x 4 s).
var applies_burn := false
var burn_duration := 4.0
var burn_dps_frac := 0.03


## Gives a blow of the hero's its strength; `stop` replaces that strength's own hit stop (the combos').
func land_as(how: int, stop := -1.0) -> void:
	strength = how
	hitstop = Impact.STOP[how] if stop < 0.0 else stop


## A hero skill's hit: 1.5x threat, and it staggers elites (D58).
func is_skill() -> bool:
	return kind in [&"skill", &"counter", &"spin", &"roar"]


## Called by the target: fills after_defense_damage, damage, guard_damage and was_blocked
## from raw_damage.
func resolve(target_def: float, blocked := false) -> void:
	var r := CombatMath.resolve_damage(raw_damage, is_crit, crit_multiplier, target_def)
	after_defense_damage = r.after_def
	damage = 0.0 if blocked else after_defense_damage
	guard_damage = after_defense_damage if blocked else 0.0
	was_blocked = blocked


## The numbers of a resolved hit, kept as an actor's last hit taken / dealt.
func snapshot() -> Dictionary:
	return {"raw": raw_damage, "after_def": after_defense_damage, "final": damage,
			"guard": guard_damage, "is_crit": is_crit, "was_blocked": was_blocked}
