extends RefCounted
## Drop-in slot system. Real models live in res://assets/processed/<file>.glb and are
## listed in res://assets/registry.json. try_instance() returns null when the file is
## missing, so callers can build a clearly-labelled placeholder instead.

const REGISTRY_PATH := "res://assets/registry.json"
static var _data: Dictionary = {}


static func _load() -> void:
	if not _data.is_empty():
		return
	if FileAccess.file_exists(REGISTRY_PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(REGISTRY_PATH))
		if parsed is Dictionary:
			for a in parsed.get("assets", []):
				_data[a["id"]] = a
	if _data.is_empty():
		_data["_none"] = {}


static func try_instance(id: String) -> Node3D:
	_load()
	if not _data.has(id):
		return null
	var path: String = _data[id].get("path", "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res is PackedScene:
		return res.instantiate() as Node3D
	return null


static func status() -> Dictionary:
	_load()
	var have := 0
	var total := 0
	for id in _data:
		if id == "_none":
			continue
		total += 1
		var path: String = _data[id].get("path", "")
		if path != "" and ResourceLoader.exists(path):
			have += 1
	return {"loaded": have, "slots": total}
