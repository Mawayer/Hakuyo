class_name AssetConfig
extends RefCounted
## Read-only access to config/assets.cfg.

const PATH := "res://config/assets.cfg"

static var _cfg: ConfigFile


static func get_value(section: String, key: String, default: Variant = null) -> Variant:
	if _cfg == null:
		reload()
	return _cfg.get_value(section, key, default)


static func sections() -> PackedStringArray:
	if _cfg == null:
		reload()
	return _cfg.get_sections()


static func reload() -> void:
	_cfg = ConfigFile.new()
	var err := _cfg.load(PATH)
	if err != OK:
		push_warning("[AssetConfig] Could not load %s (error %d). Using placeholders." % [PATH, err])


## Gives a model that isn't wired into the game yet a section of its own, in memory only: the cultist's,
## with this model, height and attack clip. A recolour of the cultist (attack "swipe") moves as he does.
## Any other body keeps none of the clips baked for his size, and swings with its own clip's timing.
static func borrow_monster(id: String, model: String, height: float, attack: String, own_clips := {}) -> void:
	sections()  # loads the config once
	for key in _cfg.get_section_keys("monster"):
		_cfg.set_value(id, key, _cfg.get_value("monster", key))
	_cfg.set_value(id, "model", model)
	_cfg.set_value(id, "height", height)
	var clips: Dictionary = _cfg.get_value(id, "clips").duplicate(true)
	if attack != "swipe":
		for key in ["extra_anims", "combat_idle"]:
			if _cfg.has_section_key(id, key):
				_cfg.erase_section_key(id, key)
		clips["attack"] = (_cfg.get_value("monster", "borrowed_attack") as Dictionary).duplicate()
		clips["attack"]["clip"] = attack
	for key: String in own_clips:
		clips[key] = (clips.get(key, {}) as Dictionary).merged(own_clips[key], true)
	_cfg.set_value(id, "clips", clips)


## Loads a resource listed in the config, or returns null (with a warning if a path was set but is missing).
static func load_resource(section: String, key: String) -> Resource:
	var path: String = str(get_value(section, key, ""))
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		push_warning("[AssetConfig] [%s] %s = \"%s\" not found. Using placeholder." % [section, key, path])
		return null
	return load(path)
