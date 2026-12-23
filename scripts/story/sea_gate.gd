class_name SeaGate
extends Node3D
## The bottom of Tide Cave: the Bell Warden's fight as the story tells it, and what comes after. One room
## until the seven-room cave is built. The first time he kneels at the end and has to be told; later runs
## are the cave's memory of him. Story section 2, Quest 5.

const LETTER := "To the keeper of the sea-gate bell.\nTwo seats. Mine can stay empty if it must. The other is for someone not yet born. Returning.\nRing for this one, Nagi. Every tide, however long it takes.\nAnd when they are standing in front of you, keep ringing.\nI had to put a name in the book, or there would be no crossing. There is something over the hill that hunts names. While you ring, it can't hear one.\nIf you ever st"
const CHEST := Vector3(2.6, 0, -4.4)
const TORII := Vector3(0, 0, -7.2)
const WAY_OUT := Vector3(0, 0, 7.4)
const HARD_HP := 1.6
const HARD_DAMAGE := 1.35
const TIPS := {
	&"crimson_bell_slam": ["Your shield stops the red ring too. Keep a third of your guard for it.", "You can't outrun the red ring. Dash through it as it lands."],
	&"twin_reap": ["It's two swings, and the second is wider. Keep the shield up for both.", "It's two swings, and the second is wider. Save a Dash for it."],
	&"sea_gate_lunge": ["He lunges in a straight lane. Block, then Shield Bash.", "He lunges in a straight lane. Step out of it sideways, then cut."],
	&"echoing_toll": ["The cracked bell answers him. Stay away from it.", "He stands still until the cracked bell answers. Get past the first ring, keep clear of the bell, and cut."],
	&"claw_sweep": ["His quickest swing. Block it, then Shield Bash.", "His quickest swing. Step out, then cut."],
}
const NAME_OF := {"guardian": ["H — — —", "HOLD — — —", "HOLDFAST"], "duelist": ["E — — —", "EBB & — — —", "EBB & FLOOD"]}
const ECHO_SAYS := {"guardian": "One more pace. This one's forward.", "duelist": "I only ran the road. You finish it."}
## Shiori before the bell, by class; after a loss, by how far he fell; and after a clear (story section 4).
const WARNS := {
	"guardian": ["Violet is borrowed shrine craft. Block it.", "Red is older. Hold firm, or step back."],
	"duelist": ["Violet is borrowed shrine craft. Slip past it.", "Red is older. Go through it, not away."],
}
const AFTER_LOSS := [[15, "So close. He almost looked up."], [45, "Your weapon remembered. So will you."], [75, "You had him listening."], [101, "He was never quick. Use that."]]
const FAREWELL := "He kept the sea-gate bell until the hunger stretched him… rest now."
const AFTER_CLEAR := ["That isn't him. The cave remembers him.", "Quieter every time.", "He'd have liked you. He'd never have said."]
const VIOLET := Color("c79bff")

@onready var hero: Hero = $Hero
@onready var arena: Node3D = $Arena
@onready var rig: Node3D = $CameraRig
@onready var hud: CanvasLayer = $HUD

var story: StoryLog
var spots: StorySpots
var cards: StoryCards
var boss: Monster
var first := true  ## the story's own fight
var hard := false
var opened := false  ## this run's chest
var fell := false  ## he is gone
var scripted := true
var last_move := &""
var _said := {}
var _kneel_t := -1.0
var _chest: Node3D
var _rope: Node3D


static func note_text(whole: bool) -> String:
	return StoryWorld.NOTE if not whole else StoryWorld.NOTE.replace("— — — will — — — you in.", "Nagi will ring you in.")


func _ready() -> void:
	story = Game.story
	scripted = not Game.automated
	first = not story.holds("flag:landed")
	hard = bool(story.flag("cave_hard")) and story.is_done("q5")
	spots = StorySpots.new()
	add_child(spots)
	spots.hero = hero
	cards = StoryCards.new()
	cards.instant = Game.automated
	add_child.call_deferred(cards)
	add_child.call_deferred(QuestWindow.new())
	var tracker := QuestTracker.new()
	add_child.call_deferred(tracker)
	_dress()
	spots.add("tell", Vector3.ZERO, "Tell him", "!flag:landed", tell, null, 0.0, func() -> bool: return is_instance_valid(boss) and boss.kneeling).reach = 3.4
	spots.add("chest", CHEST, "Open", "!flag:none", open_chest, null, 1.0, func() -> bool: return fell and not opened and not (story.is_active("q5") and story.flags.has("chest"))).reach = 2.4
	spots.add("leaf", TORII + Vector3(0, 0, 1.0), "Look behind the torii", "step:q5:leaf", read_leaf, null).reach = 2.6
	spots.add("out", WAY_OUT, "Go back out", "!flag:none", leave, null, 0.6, _may_leave).reach = 1.8
	hero.died.connect(_on_hero_died)
	if story.is_active("q5") and not first:  # he came back for the chest and the letter
		fell = true
		_raise_chest()
		_start_shiori.call_deferred(false)
	else:
		_start.call_deferred()


## The arena's room, in the cave's colours: dark wet stone, and no sky.
func _dress() -> void:
	var stone := ($Arena/Floor as MeshInstance3D).get_active_material(0) as ShaderMaterial
	for it: Array in [["base_color", "4b4a68"], ["line_color", "302e49"], ["border_color", "252339"]]:
		stone.set_shader_parameter(it[0], Color(it[1]))
	var back := ($CameraRig/Camera3D/Background as MeshInstance3D).get_active_material(0) as ShaderMaterial
	back.set_shader_parameter("top_color", Color("151327"))
	back.set_shader_parameter("bottom_color", Color("1d3346"))
	var gate := StoryProps.torii()
	add_child(gate)
	gate.position = TORII
	_rope = StoryProps.rope()
	add_child(_rope)
	_rope.position = Vector3(0, 0.4, TORII.z + 0.4)
	for i in 4:
		var g := StoryProps.glow(Color("a050ff") if not story.holds("flag:landed") else Color("ffb45a"), 2.6)
		add_child(g)
		g.position = Vector3([-7.4, 7.4, -7.4, 7.4][i], 1.3, [-7.4, -7.4, 7.4, 7.4][i])
		var post := StoryProps.post()
		add_child(post)
		post.position = Vector3(g.position.x, 0, g.position.z)


func _start() -> void:
	boss = arena.set_boss_mode(true)
	boss.returns = false
	boss.kneels = first
	boss.hard_mode = hard
	if hard:
		boss.damage_mult = HARD_DAMAGE
		boss.max_hp *= HARD_HP
		boss.hp = boss.max_hp
	if not first:
		boss.cfg.boss.display_name = "THE BELL WARDEN"
	boss.move_started.connect(func(id: StringName) -> void: last_move = id)
	boss.died.connect(_on_boss_died)
	boss.knelt.connect(_on_knelt)
	if first:
		boss.hp_changed.connect(_on_boss_hp)
		boss.weapon_awakening_triggered.connect(_on_woke)
	_start_shiori(true)
	if first:
		warden("Boat's… still out.")
	var left := int(story.flags.get("warden_left", 0))
	if left > 0:
		story.flags.erase("warden_left")
		cards.say("Shiori", loss_line(left, int(story.flags.get("warden_losses", 1))))
	else:
		for line: String in WARNS.get(str(story.flag("class")), []):
			cards.say("Shiori", line)


func _start_shiori(at_anchor: bool) -> void:
	arena.set_shiori_enabled(true, at_anchor)
	var shiori := get_tree().get_first_node_in_group("shiori") as ShioriCompanion
	if shiori:
		shiori.quiet.assign([&"boss_entry", &"boss_defeated"])  # said here instead, in the story's words


func warden(line: String) -> void:
	cards.say("The Warden", line, VIOLET)


func _on_boss_hp(now: float, most: float) -> void:
	for it: Array in [[0.75, "Not landed. Not landed."], [0.45, "Can't stop. Still out."], [0.15, "Still… out…"]]:
		if now <= most * float(it[0]) + 0.01 and now > 0.0 and not _said.has(it[0]):
			_said[it[0]] = true
			warden(it[1])


## His line, then the name burning in, and only once he is fighting again the echo's line.
func _on_woke(_h: Hero) -> void:
	var role := str(story.flag("class"))
	if scripted:
		await get_tree().create_timer(1.2, false).timeout
	for part: String in NAME_OF[role]:
		Fx.text(hero.global_position + Vector3.UP * 1.7, part, HudKit.GOLD, 1.5, 1.1)
		if scripted:
			await get_tree().create_timer(0.7, false).timeout
	if scripted:
		await get_tree().create_timer(3.0, false).timeout
	if is_instance_valid(boss) and not boss.kneeling and not fell:
		cards.say("The echo", ECHO_SAYS[role], HudKit.GOLD)


func _on_knelt() -> void:
	_kneel_t = 0.0
	spots.spots.tell.at = boss.global_position
	hud.set_target(null)
	cards.hush()


## The only line in Region 1 he says without being asked.
func tell() -> void:
	if not is_instance_valid(boss) or not boss.kneeling:
		return
	_kneel_t = -1.0
	story.flags["landed"] = true  # the quest's own step comes when he has let go
	Game.hero_held = scripted
	cards.hush()
	cards.say(story.hero_name, "Boat's in.", HudKit.PAPER, 2.4)
	warden("…Landed?")
	warden("…Good.")
	if scripted:
		await get_tree().create_timer(8.4, false).timeout
	Game.hero_held = false
	boss.let_go()


func _on_boss_died() -> void:
	fell = true
	_rope.visible = false
	Fx.text(boss.global_position + Vector3.UP * 2.0, "❦", Color.WHITE, 1.8, 3.0)
	if scripted:
		await get_tree().create_timer(3.4, false).timeout
	_raise_chest()
	cards.say("Shiori", _clear_line(), HudKit.JADE, 5.0 if first else StoryCards.SAY_TIME)
	story.set_flag("landed_told")
	Game.save_wanted.emit()


func _raise_chest() -> void:
	var done := story.is_active("q5") and story.flags.has("chest")
	_chest = StoryProps.chest(done)
	add_child(_chest)
	_chest.position = CHEST
	spots.spots.chest.say = "Open  ·  %s  ·  %s" % [BossChest.odds_text("weapon", hard), BossChest.odds_text("armor", hard)]
	if not done:
		Fx.ring(CHEST, 1.6, HudKit.GOLD, 0.6)
		Fx.shake(0.25)


func open_chest() -> void:
	opened = true
	var got := BossChest.open(hard, story.is_active("q5"), Game.loot_rng, give)
	_chest.queue_free()
	_chest = StoryProps.chest(true)
	add_child(_chest)
	_chest.position = CHEST
	var rare := got.any(func(l: String) -> bool: return l.begins_with("RARE"))
	Fx.ring(CHEST, 2.8, Color("f09a3e") if rare else Color("5cc975"), 0.9)
	Sfx.play(&"weapon_awaken" if rare else &"lantern_catch")
	Game.note_posted.emit("  ·  ".join(got) if not got.is_empty() else "Coins. Nothing rare this time")
	if story.is_active("q5"):
		cards.say("Shiori", "The rope's gone. There's nothing left to ring.")
	story.set_flag("chest")
	Game.save_wanted.emit()


func give(id: StringName) -> void:
	if ItemDB.type(id) == "gear":
		Game.grant_item(id)
	else:
		for i in Game.story_bag.add(id):
			Game.story_bag.keep(id)
	Game.looted.emit(id, 1)


func read_leaf() -> void:
	await cards.play([{"text": LETTER, "look": "letter"}, {"text": note_text(true), "look": "paper"}])
	story.set_flag("leaf")
	Game.save_wanted.emit()


## Not in the middle of the fight, and the first time not before he has read the letter.
func _may_leave() -> bool:
	if story.is_active("q5") and story.holds("flag:landed"):
		return story.holds("flag:leaf")
	return fell or not is_instance_valid(boss) or boss.state == Monster.State.IDLE and not boss.kneeling


func leave() -> void:
	story.flags["at"] = "gate"
	Game.travel("res://scenes/dusk_coast.tscn")


# ---------------------------------------------------------------- losing
func _on_hero_died() -> void:
	if not is_instance_valid(boss):
		return
	cards.hush()
	var left := ceili(boss.hp / boss.max_hp * 100.0)
	var best := int(story.flags.get("warden_best", 101))
	var lost := int(story.flags.get("warden_losses", 0)) + 1
	story.flags["warden_losses"] = lost
	story.flags["warden_left"] = maxi(left, 1)
	story.flags["warden_best"] = mini(best, left)
	var line := "He fell to %d%%." % left
	if best <= 100:
		line += " Your best is %d%%." % mini(best, left)
	if left < 45:
		line += " Your weapon woke. It will wake again."
	hud._death_card.lines.assign(["The bell rings on.", line, tip(lost)])
	hud._death_card.queue_redraw()
	Game.save_wanted.emit()


static func loss_line(left: int, losses: int) -> String:
	if losses == 1:
		return "That isn't anger. He's working."
	if losses % 3 == 0:
		return "He's as tired as you are."
	for it: Array in AFTER_LOSS:
		if left < int(it[0]):
			return it[1]
	return AFTER_LOSS[-1][1]


func _clear_line() -> String:
	if first:
		return FAREWELL
	if hard and not story.flags.has("hard_told"):
		story.flags["hard_told"] = true
		return "The red lantern, and you're still standing. Hm."
	var again := int(story.flags.get("warden_again", 0))
	story.flags["warden_again"] = again + 1
	return AFTER_CLEAR[0 if again == 0 else 1 + again % 2]


func tip(losses: int) -> String:
	if losses % 3 == 0:
		return "Bring potions. %s drinks one, even here." % Controls.key_label(&"use_potion")
	var both: Array = TIPS.get(last_move, TIPS[&"claw_sweep"])
	return both[0 if str(story.flag("class")) == "guardian" else 1]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and not event.is_echo() and spots.free_hands():
		spots.press()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _kneel_t >= 0.0:
		var was := _kneel_t
		_kneel_t += delta
		if was < 8.0 and _kneel_t >= 8.0:
			cards.say("Shiori", "He won't take it from me. It has to be the one who was out.")
