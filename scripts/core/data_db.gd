class_name DataDB
extends RefCounted
## The game's tables: data/<name>.json, each read once and kept. Every table is an object with a
## _provenance that says where its numbers come from. JSON has only floats, so whole numbers come
## out as ints; a field that may hold a fraction is read with float().

static var _tables := {}


static func table(name: StringName) -> Dictionary:
	if not _tables.has(name):
		var path := "res://data/%s.json" % name
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not data is Dictionary:
			push_error("[DataDB] %s is missing or isn't a JSON object" % path)
			data = {}
		_tables[name] = whole(data)
	return _tables[name]


## The same value with every whole float turned into an int.
static func whole(value: Variant) -> Variant:
	if value is float and value == floorf(value) and absf(value) < 1e15:
		return int(value)
	if value is Array:
		return (value as Array).map(whole)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = whole(value[key])
		return out
	return value
