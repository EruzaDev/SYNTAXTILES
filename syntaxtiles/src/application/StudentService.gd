extends RefCounted

const STORE = preload("res://src/infrastructure/VersionedStore.gd")
const REPO = preload("res://src/infrastructure/LessonRepository.gd")
const VALIDATOR = preload("res://src/domain/ContentValidator.gd")
const PROGRESSION = preload("res://src/domain/StudentProgression.gd")
const ARCHIVE = preload("res://src/infrastructure/RoundArchive.gd")
const BADGES = preload("res://src/domain/BadgeProgression.gd")
const CURATED = preload("res://src/infrastructure/CuratedLessonStore.gd")
const BUSINESS_DRAFTS := [
	"res://data/lessons/business_letters/lesson-request.json",
	"res://data/lessons/business_letters/lesson-inquiry.json",
	"res://data/lessons/business_letters/lesson-complaint.json",
	"res://data/lessons/business_letters/lesson-application.json",
]
const BUSINESS_LESSON_ID := "lesson-business-letters"
const LEGACY_BUSINESS_IDS := ["lesson-request", "lesson-inquiry", "lesson-complaint", "lesson-application"]
var base: String
var store
var repo
var lessons: Array = []
var settings := {
	"schema_version": 1,
	"active_lesson_id": "",
	"music": true,
	"sound": true,
	"music_volume": 0.8,
	"sound_volume": 0.85,
	"reduced_motion": false,
	"large_text": false,
	"player_name": "",
	"player_gender": "",
	"last_map_level_index": 0,
}
var error := ""
var development := false

func _init(path: String = "user://store") -> void:
	base = path
	store = STORE.new(base)
	repo = REPO.new(base)


func load_all() -> void:
	lessons.clear()
	error = ""
	var saved: Dictionary = store.read("settings", "student")
	if saved.ok:
		for key in settings:
			if saved.data.has(key) and typeof(saved.data[key]) == typeof(settings[key]): settings[key] = saved.data[key]
	elif saved.error != "not found": error = "Settings could not be read: " + str(saved.error)
	var recovery: Dictionary = ARCHIVE.new(base).reconcile()
	if not recovery.ok: error = "Progress could not be recovered: " + str(recovery.error)
	var bundled := DirAccess.open("res://data/lessons")
	if bundled:
		for file in bundled.get_files():
			if file.ends_with(".json"):
				var loaded: Dictionary = repo.load_bundled("res://data/lessons/" + file)
				if loaded.ok: _offer(loaded.data)
	var custom := DirAccess.open(base.path_join("lessons"))
	var ids := {}
	if custom:
		for file in custom.get_files():
			if file.ends_with(".0.json") or file.ends_with(".1.json"): ids[file.substr(0, file.length() - 7)] = true
		for id in ids:
			var loaded: Dictionary = repo.load_custom(id)
			if loaded.ok: _offer(loaded.data)
	for curated in CURATED.list_downloaded():
		_offer_curated(curated)
	if DisplayServer.get_name() != "headless":
		_load_bundled_docx_lessons()
	lessons.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.title).naturalnocasecmp_to(str(b.title)) < 0)
	if active().is_empty() and not lessons.is_empty(): settings.active_lesson_id = lessons[0].lesson_id
	_apply_preferences()


func _load_bundled_docx_lessons() -> void:
	# Default 0.1.0 SYNTAXTILES Adventure: starts with the simple progressive 0.1.0 starter levels
	# ("Birds sing songs." -> Compound -> Complex -> Compound-Complex), followed by sentences_draft.json
	# ordered from simplest to hardest.
	var starter_loaded: Dictionary = repo.load_bundled("res://data/lessons/development_fixture.json")
	var sent_loaded: Dictionary = repo.load_bundled("res://data/lessons/sentences_draft.json")
	if not starter_loaded.ok or not (starter_loaded.data is Dictionary):
		return
	var classic: Dictionary = starter_loaded.data.duplicate(true)
	classic.lesson_id = BUSINESS_LESSON_ID
	classic.title = "SYNTAXTILES Classic"
	var merged_levels: Array = []
	for lvl in classic.get("levels", []):
		if lvl is Dictionary:
			merged_levels.append(lvl.duplicate(true))
	if sent_loaded.ok and sent_loaded.data is Dictionary:
		var extra: Array = []
		for lvl in sent_loaded.data.get("levels", []):
			if lvl is Dictionary:
				extra.append(lvl.duplicate(true))
		var order_rank := {"simple": 0, "compound": 1, "complex": 2, "compound_complex": 3}
		extra.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ea: Array = a.get("exercises", [])
			var eb: Array = b.get("exercises", [])
			var sa: Dictionary = ea[0] if not ea.is_empty() and ea[0] is Dictionary else {}
			var sb: Dictionary = eb[0] if not eb.is_empty() and eb[0] is Dictionary else {}
			var ra: int = int(order_rank.get(str(sa.get("structure", "simple")), 4))
			var rb: int = int(order_rank.get(str(sb.get("structure", "simple")), 4))
			if ra != rb:
				return ra < rb
			return str(sa.get("sentence", "")).length() < str(sb.get("sentence", "")).length()
		)
		for lvl in extra:
			var copy: Dictionary = _prefix_nested_ids(lvl, "s-%d-" % (merged_levels.size() + 1))
			merged_levels.append(copy)
	classic.levels = merged_levels
	_migrate_business_progress(classic)
	_offer_curated(classic)
	if CURATED.list_downloaded().is_empty():
		settings.active_lesson_id = BUSINESS_LESSON_ID


func _prefix_nested_ids(val: Variant, prefix: String) -> Variant:
	if val is Dictionary:
		var out := {}
		for k in val:
			var v = val[k]
			if k in ["level_id", "exercise_id", "token_id", "clause_id", "component_id", "question_id", "choice_id", "correct_choice_id", "id", "scope_id"] and v is String and not v.is_empty():
				out[k] = prefix + v
			else:
				out[k] = _prefix_nested_ids(v, prefix)
		return out
	if val is Array:
		var arr := []
		for item in val:
			arr.append(_prefix_nested_ids(item, prefix))
		return arr
	return val


func _offer_curated(lesson: Dictionary) -> void:
	for entry in lessons:
		if str(entry.get("lesson_id", "")) == str(lesson.get("lesson_id", "")):
			lessons.erase(entry)
			break
	lessons.append(lesson.duplicate(true))


func import_curated_lesson(raw: Dictionary) -> Dictionary:
	var saved := CURATED.save_lesson(raw)
	if saved.is_empty():
		return {"ok": false, "error": "Could not save curated lesson locally"}
	_offer_curated(saved)
	settings.active_lesson_id = str(saved.lesson_id)
	save_settings()
	return {"ok": true, "lesson": saved}


func is_active_curated() -> bool:
	return str(active().get("format", "")) == "syntaxtiles_curated_lesson"


func remove_curated_lesson(lesson_id: String) -> void:
	CURATED.delete_downloaded(lesson_id)
	for entry in lessons:
		if str(entry.get("lesson_id", "")) == lesson_id:
			lessons.erase(entry)
			break
	if str(settings.get("active_lesson_id", "")) == lesson_id:
		settings["active_lesson_id"] = str(lessons[0].lesson_id) if not lessons.is_empty() else ""
		save_settings()


func _offer(lesson: Dictionary) -> void:
	if not VALIDATOR.new().validate(lesson, true).is_empty(): return
	for entry in lessons:
		if entry.lesson_id == lesson.lesson_id:
			if int(lesson.lesson_version) > int(entry.lesson_version):
				lessons.erase(entry)
				break
			return
	lessons.append(lesson.duplicate(true))


func enable_development_fixture(use_sentences: bool = false) -> bool:
	if not OS.is_debug_build(): return false
	if use_sentences: return enable_business_letter_drafts()
	var loaded: Dictionary = repo.load_bundled("res://data/lessons/development_fixture.json")
	if not loaded.ok or not loaded.diagnostics.is_empty(): return false
	lessons = [loaded.data]
	settings.active_lesson_id = loaded.data.lesson_id
	development = true
	return true


func enable_business_letter_drafts() -> bool:
	if not OS.is_debug_build(): return false
	var combined: Dictionary = {}
	for path in BUSINESS_DRAFTS:
		var loaded: Dictionary = repo.load_bundled(path)
		if not loaded.ok or not loaded.diagnostics.is_empty(): return false
		if combined.is_empty():
			combined = loaded.data.duplicate(true)
			combined.lesson_id = BUSINESS_LESSON_ID
			combined.title = "Business Letters (Draft)"
			combined.levels = []
		combined.levels.append_array(loaded.data.levels.duplicate(true))
	if combined.levels.size() != 20 or not VALIDATOR.new().validate(combined, false).is_empty(): return false
	var migrated := _migrate_business_progress(combined)
	if not migrated.ok:
		error = "Business-letter progress could not be migrated: " + str(migrated.error)
		return false
	lessons = [combined]
	settings.active_lesson_id = BUSINESS_LESSON_ID
	development = true
	return true


## Copy old topic progress once; retain the original saves and attempt history.
## The new lesson uses its own ID, so legacy attempt reconciliation stays separate.
func _migrate_business_progress(lesson: Dictionary) -> Dictionary:
	var current: Dictionary = store.read("progress", BUSINESS_LESSON_ID)
	if not current.ok and current.error != "not found": return current
	var data: Dictionary = current.get("data", {"schema_version": 1, "levels": {}, "processed_attempts": []}).duplicate(true)
	if data.get("schema_version") != 1 or not data.get("levels") is Dictionary or not data.get("processed_attempts") is Array:
		return {"ok": false, "error": "invalid combined progress"}
	if data.get("business_topics_migrated", false) == true: return {"ok": true}
	var valid_ids := {}
	for level in lesson.levels: valid_ids[level.level_id] = true
	for legacy_id in LEGACY_BUSINESS_IDS:
		var previous: Dictionary = store.read("progress", legacy_id)
		if not previous.ok:
			if previous.error == "not found": continue
			return previous
		var old: Dictionary = previous.data
		if old.get("schema_version") != 1 or not old.get("levels") is Dictionary or not old.get("processed_attempts") is Array:
			return {"ok": false, "error": "invalid legacy progress"}
		for level_id in old.levels:
			if valid_ids.has(level_id) and not data.levels.has(level_id):
				if not old.levels[level_id] is Dictionary: return {"ok": false, "error": "invalid legacy level"}
				data.levels[level_id] = old.levels[level_id].duplicate(true)
		for id in old.processed_attempts:
			if id not in data.processed_attempts: data.processed_attempts.append(id)
	# Lesson-complete awards for five-level topics must not imply completion of 20 levels.
	# Original award records remain intact in the old saves; other awards are derived.
	data.business_topics_migrated = true
	return store.write("progress", BUSINESS_LESSON_ID, data)


func active() -> Dictionary:
	for lesson in lessons:
		if lesson.lesson_id == settings.active_lesson_id: return lesson
	return {}


func select_lesson(id: String) -> Dictionary:
	for lesson in lessons:
		if lesson.lesson_id == id:
			settings.active_lesson_id = id
			return save_settings()
	return {"ok": false, "error": "Lesson is not published"}


func has_player_profile() -> bool:
	return not str(settings.get("player_gender", "")).is_empty()


func set_player_profile(display_name: String, gender: String) -> Dictionary:
	var clean_name := display_name.strip_edges().substr(0, 20)
	if clean_name.is_empty():
		clean_name = "Adventurer"
	var clean_gender := "female" if gender.to_lower() == "female" else "male"
	settings["player_name"] = clean_name
	settings["player_gender"] = clean_gender
	return save_settings()


func set_last_map_level_index(idx: int) -> Dictionary:
	settings["last_map_level_index"] = maxi(0, idx)
	return save_settings()


func save_settings() -> Dictionary:
	_apply_preferences()
	return store.write("settings", "student", settings)


func _apply_preferences() -> void:
	Engine.set_meta("syntaxtiles_reduced_motion", settings.reduced_motion)
	Engine.set_meta("syntaxtiles_large_text", settings.large_text)
	Engine.set_meta("syntaxtiles_sfx_enabled", bool(settings.sound))
	Engine.set_meta("syntaxtiles_music_enabled", bool(settings.music))
	Engine.set_meta("syntaxtiles_music_volume", clampf(float(settings.get("music_volume", 0.8)), 0.0, 1.0))
	Engine.set_meta("syntaxtiles_sound_volume", clampf(float(settings.get("sound_volume", 0.85)), 0.0, 1.0))
	for entry in [["Music", "music"], ["SFX", "sound"]]:
		var bus := AudioServer.get_bus_index(entry[0])
		if bus >= 0: AudioServer.set_bus_mute(bus, not settings[entry[1]])


func progress() -> Dictionary:
	var lesson := active()
	if lesson.is_empty(): return {"ok": false, "error": "No approved lesson available"}
	var result: Dictionary = store.read("progress", lesson.lesson_id)
	if not result.ok and result.error == "not found": return {"ok": true, "data": {"levels": {}}}
	if not result.ok: return result
	if not result.data.get("levels") is Dictionary: return {"ok": false, "error": "Invalid progress data"}
	for level in result.data.levels.values():
		if not level is Dictionary or not level.get("exercises", {}) is Dictionary: return {"ok": false, "error": "Invalid level progress"}
		if not (level.get("best_points", 0) is int or level.get("best_points", 0) is float) or not level.get("unlocked_next", false) is bool: return {"ok": false, "error": "Invalid level progress"}
		if not (level.get("best_stars", 0) is int or level.get("best_stars", 0) is float) or int(level.get("best_stars", 0)) < 0 or int(level.get("best_stars", 0)) > 3: return {"ok": false, "error": "Invalid level stars"}
		for exercise in level.get("exercises", {}).values():
			if not exercise is Dictionary or not exercise.get("completed") is bool or not exercise.get("unlocked_next") is bool: return {"ok": false, "error": "Invalid exercise progress"}
			if not (exercise.get("best_stars", 0) is int or exercise.get("best_stars", 0) is float) or int(exercise.get("best_stars", 0)) < 0 or int(exercise.get("best_stars", 0)) > 3: return {"ok": false, "error": "Invalid exercise stars"}
	return result


func level_states() -> Dictionary:
	if is_active_curated():
		return {"ok": true, "data": CURATED.build_level_states(active())}
	var result := progress()
	if not result.ok: return result
	return {"ok": true, "data": PROGRESSION.levels(active(), result.data)}


func badges() -> Dictionary:
	var result := progress()
	if not result.ok: return result
	var entries := BADGES.evaluate(active(), result.data)
	if entries.is_empty(): return {"ok": false, "error": "Badge catalog is unavailable or invalid"}
	return {"ok": true, "data": entries}


func playable(level_id: String = "") -> Dictionary:
	var result := level_states()
	if not result.ok: return result
	for level in result.data:
		if (level_id.is_empty() and level.current) or (not level_id.is_empty() and level.level_id == level_id):
			if not level.unlocked: return {"ok": false, "error": "Level is locked"}
			return {"ok": true, "level_id": level.level_id, "exercise_id": level.exercise_id}
	return {"ok": false, "error": "Level not found"}
