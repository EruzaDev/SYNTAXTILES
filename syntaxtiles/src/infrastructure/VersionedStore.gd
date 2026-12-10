extends RefCounted

## Two independent, checksummed slots preserve the previous valid generation.
## Single-process writer only. Callers own semantic validation of payloads.
const VERSION := 1
var _base: String


func _init(base: String = "user://store") -> void:
	_base = base.trim_suffix("/")


func write(kind: String, id: String, data: Dictionary) -> Dictionary:
	if not _base.begins_with("user://") or _base.contains(".."): return {"ok": false, "error": "invalid storage base"}
	if not _valid_key(kind) or not _valid_key(id): return {"ok": false, "error": "invalid key"}
	var current := read(kind, id)
	if current.get("error") == "unsupported version": return current
	if current.get("error") == "corrupt": return current
	var generation: int = int(current.get("generation", 0)) + 1
	var payload := JSON.stringify(data, "", true)
	var envelope := {"version": VERSION, "generation": generation, "payload": payload, "sha256": payload.sha256_text()}
	var dir := _base.path_join(kind)
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	if err != OK: return {"ok": false, "error": "cannot create directory"}
	var slot := dir.path_join(id + "." + str(generation % 2) + ".json")
	var file := FileAccess.open(slot, FileAccess.WRITE)
	if file == null: return {"ok": false, "error": "cannot open save"}
	file.store_string(JSON.stringify(envelope))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK: return {"ok": false, "error": "write failed"}
	var saved := _read_slot(slot)
	if not saved.ok or saved.get("generation") != generation: return {"ok": false, "error": "save verification failed"}
	return {"ok": true, "generation": generation}


func read(kind: String, id: String) -> Dictionary:
	if not _base.begins_with("user://") or _base.contains(".."): return {"ok": false, "error": "invalid storage base"}
	if not _valid_key(kind) or not _valid_key(id): return {"ok": false, "error": "invalid key"}
	var dir := _base.path_join(kind)
	var best := {}
	var any := false
	var invalid := false
	for index in range(2):
		var path := dir.path_join(id + "." + str(index) + ".json")
		if not FileAccess.file_exists(path): continue
		any = true
		var value := _read_slot(path)
		if value.get("error") == "unsupported version": return value
		if not value.ok:
			invalid = true
			continue
		if best.is_empty() or value.generation > best.generation: best = value
	if best.is_empty(): return {"ok": false, "error": "corrupt" if any else "not found"}
	best["recovered"] = invalid
	return best


func _read_slot(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return {"ok": false, "error": "unreadable"}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK: return {"ok": false, "error": "corrupt"}
	var parsed: Variant = json.data
	if not parsed is Dictionary: return {"ok": false, "error": "corrupt"}
	if not parsed.has("version"): return {"ok": false, "error": "corrupt"}
	if parsed.get("version") != VERSION: return {"ok": false, "error": "unsupported version"}
	var payload: Variant = parsed.get("payload")
	var generation: Variant = parsed.get("generation")
	if not payload is String or payload.sha256_text() != parsed.get("sha256") or not (generation is float or generation is int) or generation < 1 or float(generation) != floor(float(generation)):
		return {"ok": false, "error": "corrupt"}
	var data: Variant = JSON.parse_string(payload)
	if not data is Dictionary: return {"ok": false, "error": "corrupt"}
	return {"ok": true, "generation": int(parsed.generation), "data": data}


func _valid_key(key: String) -> bool:
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$")
	return regex.search(key) != null
