extends RefCounted

const Store = preload("res://src/infrastructure/VersionedStore.gd")
const Validator = preload("res://src/domain/ContentValidator.gd")
var _store


func _init(base: String = "user://store") -> void:
	_store = Store.new(base)


func load_bundled(path: String) -> Dictionary:
	if not path.begins_with("res://data/lessons/") or path.contains("..") or not path.ends_with(".json"):
		return {"ok": false, "error": "invalid bundled path"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return {"ok": false, "error": "not found"}
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary: return {"ok": false, "error": "invalid JSON"}
	return {"ok": true, "data": data, "diagnostics": Validator.new().validate(data)}


func save_custom(lesson: Dictionary) -> Dictionary:
	var id: Variant = lesson.get("lesson_id")
	if not id is String: return {"ok": false, "error": "missing lesson id"}
	var version: Variant = lesson.get("lesson_version")
	if not (version is int or version is float) or version < 1 or float(version) != floor(float(version)):
		return {"ok": false, "error": "invalid lesson version"}
	if lesson.get("status") == "approved" and not Validator.new().validate(lesson, true).is_empty():
		return {"ok": false, "error": "publication validation failed"}
	var key := _version_key(id, int(version))
	var archived: Dictionary = _store.read("lesson_versions", key)
	if archived.ok and archived.data != lesson: return {"ok": false, "error": "published version is immutable"}
	if not archived.ok and archived.get("error") != "not found": return archived
	var existing: Dictionary = _store.read("lessons", id)
	if existing.ok and existing.data.get("status") == "approved" and existing.data != lesson and int(version) <= int(existing.data.get("lesson_version", 0)):
		return {"ok": false, "error": "published lesson is immutable; use a newer lesson version"}
	if lesson.get("status") == "approved":
		if not archived.ok:
			var saved: Dictionary = _store.write("lesson_versions", key, lesson)
			if not saved.ok: return saved
	return _store.write("lessons", id, lesson)


func load_custom(id: String) -> Dictionary:
	var result: Dictionary = _store.read("lessons", id)
	if result.ok: result["diagnostics"] = Validator.new().validate(result.data)
	return result


func load_version(id: String, version: int) -> Dictionary:
	if version < 1: return {"ok": false, "error": "invalid lesson version"}
	var result: Dictionary = _store.read("lesson_versions", _version_key(id, version))
	if result.ok and (result.data.get("lesson_id") != id or int(result.data.get("lesson_version", 0)) != version):
		return {"ok": false, "error": "version identity mismatch"}
	return result


func _version_key(id: String, version: int) -> String:
	return "v-" + (id + ":" + str(version)).sha256_text()
