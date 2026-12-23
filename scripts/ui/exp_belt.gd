class_name ExpBelt
extends Control
## The strip under the skill bar (Astra pack 38): the level's EXP on a bronze bar in ten parts, and
## the coins beside it. EXP runs up to its new value, crossing into the next level on the way; what
## a death took trails behind in amber like lost HP. It redraws only when something it shows changes.

const WELL := Rect2(549, 1032, 822, 30)
const BAR := Rect2(565, 1040, 535, 13)
const TEXT_AT := Vector2(1236, 1047)
const PURSE := Rect2(1392, 1030, 126, 34)
const PARTS := 10
const COUNT_TIME := 0.6  ## seconds for the coins to count up

var readout := ""
var coin_text := ""
var _progress: PlayerProgress
var _at := 0.0  ## what the bar shows, as level + share of its bar
var _goal := 0.0
var _trail := 0.0
var _trail_hold := 0.0
var _flash := 0.0
var _coins := 0.0
var _coin_rate := 0.0
var _coin_pop := 0.0
var _coin_gain: Label
var _gain_sum := 0
var _gain_t := 0.0
var _drawn := []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_coin_gain = HudKit.label(22, HudKit.GOLD, 7)
	_coin_gain.size = Vector2(PURSE.size.x, 28)
	_coin_gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coin_gain.modulate.a = 0.0
	add_child(_coin_gain)


## The level the bar has reached so far: the tag under the portrait turns with it.
func shown_level() -> int:
	return clampi(floori(_at), 1, PlayerProgress.max_level())


func purse_rect() -> Rect2:
	return PURSE.grow_individual(13, 8, 0, 8)  # the coins stick out


static func _place(p: PlayerProgress) -> float:
	var bar := p.bar_c()
	return p.level + (float(bar.x) / bar.y if bar.y > 0 else 0.0)


## The progress lives on in Game after this HUD is gone.
func _exit_tree() -> void:
	if _progress and _progress.gained.is_connected(_on_gained):
		_progress.gained.disconnect(_on_gained)
	_progress = null


func tick(p: PlayerProgress, dt: float) -> void:
	var goal := _place(p)
	if p != _progress:  # another hero's: no run-up from the last one's
		if _progress:
			_progress.gained.disconnect(_on_gained)
		_progress = p
		p.gained.connect(_on_gained)
		_at = goal
		_coins = p.coins
		_goal = goal
	if goal != _goal:
		if goal < _at:
			_trail = _at if floori(_at) == floori(goal) else 0.0
			_trail_hold = 0.6
			_at = goal
		_goal = goal
	if _at < _goal:
		var was := floori(_at)
		_at = minf(_goal, _at + maxf(0.12, (_goal - _at) * 3.5) * dt)
		if floori(_at) > was:
			_flash = 1.0
			_trail = 0.0
	_trail_hold = maxf(_trail_hold - dt, 0.0)
	if _trail > 0.0 and _trail_hold <= 0.0:
		_trail -= dt * 0.25
		if _trail <= _at:
			_trail = 0.0
	_flash = maxf(_flash - dt * 1.4, 0.0)
	_tick_coins(p.coins, dt)
	_refresh(p)


func _on_gained(_exp_c: int, coins: int) -> void:
	if coins <= 0:
		return
	_gain_sum = coins + (_gain_sum if _gain_t > 0.0 else 0)  # a pack falling together is one number
	_gain_t = 1.4
	_coin_gain.text = "+%s" % HudKit.number(_gain_sum)
	_coin_pop = 1.0


func _tick_coins(coins: int, dt: float) -> void:
	if _coins != coins:
		if _coin_rate == 0.0:
			_coin_rate = maxf(absf(coins - _coins) / COUNT_TIME, 4.0)
		_coins = move_toward(_coins, coins, _coin_rate * dt)
	else:
		_coin_rate = 0.0
	_coin_pop = maxf(_coin_pop - dt * 4.0, 0.0)
	_gain_t = maxf(_gain_t - dt, 0.0)
	_coin_gain.modulate.a = clampf(_gain_t / 0.4, 0.0, 1.0)
	_coin_gain.position = PURSE.position + Vector2(8, -34.0 - 14.0 * (1.0 - clampf(_gain_t / 1.4, 0.0, 1.0)))


func _refresh(p: PlayerProgress) -> void:
	var at := shown_level()
	var need := int(PlayerProgress.row(at).exp_to_next)
	if need == 0:
		readout = "Highest level"
	else:
		var have := floori((_at - at) * need + 0.001) if _at < _goal else p.bar_c().x / 100
		readout = "EXP  %s / %s" % [HudKit.number(have), HudKit.number(need)]
	coin_text = HudKit.number(roundi(_coins))
	var wide := BAR.size.x
	var state := [readout, coin_text, roundi(_share(_at) * wide), roundi(_share(minf(_goal, at + 1.0)) * wide),
			roundi(_share(_trail) * wide) if _trail > 0.0 else 0, roundi(_flash * 12.0), roundi(_coin_pop * 10.0)]
	if state != _drawn:
		_drawn = state
		queue_redraw()


## A place on the bar of the level being shown, 0 to 1.
func _share(place: float) -> float:
	return 1.0 if shown_level() == PlayerProgress.max_level() else clampf(place - shown_level(), 0.0, 1.0)


func _draw() -> void:
	if _drawn.is_empty():
		return
	HudKit.frame(self, &"well", WELL, 9.0)
	HudKit.frame(self, &"well", BAR.grow(4), 6.0)
	HudKit.frame(self, &"strap", PURSE, 10.0)
	HudKit.bar(self, BAR, _share(_at), HudKit.EXP, _share(_trail) if _trail > 0.0 else 0.0, false)
	var from := BAR.position.x + BAR.size.x * _share(_at)
	var to := BAR.position.x + BAR.size.x * _share(minf(_goal, shown_level() + 1.0))
	if to - from > 1.0:  # on its way: the part still to fill
		draw_rect(Rect2(from, BAR.position.y, to - from, BAR.size.y), Color(HudKit.GOLD, 0.35))
	for i in range(1, PARTS):
		draw_rect(Rect2(roundf(BAR.position.x + BAR.size.x * i / PARTS) - 1.0, BAR.position.y, 2, BAR.size.y), HudKit.DARK)
	if _flash > 0.0:
		draw_rect(BAR.grow(2), Color(HudKit.PAPER, _flash * 0.85))
		draw_rect(WELL.grow(1), Color(HudKit.GOLD, _flash), false, 3.0)
	HudKit.picture(self, HudKit.COIN, Vector2(PURSE.position.x + 12, PURSE.get_center().y), 50.0 + 8.0 * _coin_pop)
	var words := HudKit.Words.new()
	words.add(readout, TEXT_AT, 18, HudKit.PAPER, 1, true, 0, 240.0)
	words.add(coin_text, Vector2(PURSE.end.x - 14, PURSE.get_center().y), 20, HudKit.GOLD, 2, true, 0, 78.0)
	words.draw(self)
