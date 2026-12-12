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


## Loads a resource listed in the config, or returns null (with a warning if a path was set but is missing).
static func load_resource(section: String, key: String) -> Resource:
	var path: String = str(get_value(section, key, ""))
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		push_warning("[AssetConfig] [%s] %s = \"%s\" not found. Using placeholder." % [section, key, path])
		return null
	return load(path)
