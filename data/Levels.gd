class_name Levels
extends RefCounted

const PATH := "res://data/levels.json"

static var _cache: Array = []


static func _ensure() -> void:
	if not _cache.is_empty():
		return
	var raw := FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Array:
		_cache = parsed
	else:
		push_error("Failed to parse levels.json")
		_cache = []


static func count() -> int:
	_ensure()
	return _cache.size()


static func get_level(index: int) -> Dictionary:
	_ensure()
	if index < 0 or index >= _cache.size():
		return {}
	return _cache[index]


static func worlds() -> Array[Dictionary]:
	return [
		{"name": "First Flow", "from": 0, "to": 8},
		{"name": "Crossings", "from": 8, "to": 16},
		{"name": "Deep Run", "from": 16, "to": 28},
		{"name": "High Rise", "from": 28, "to": 42},
		{"name": "The Grid", "from": 42, "to": 60},
	]


static func world_for(index: int) -> Dictionary:
	for w in worlds():
		if index >= int(w["from"]) and index < int(w["to"]):
			return w
	return {"name": "Pipes", "from": 0, "to": count()}
