extends SceneTree

const CURATED = preload("res://src/infrastructure/CuratedLessonStore.gd")
const VALIDATOR = preload("res://src/domain/ContentValidator.gd")
const SERVICE = preload("res://src/application/StudentService.gd")
const MAP = preload("res://src/ui/student/AdventureMap.tscn")
const BOOT = preload("res://src/bootstrap/Main.tscn")
const CURATED_BOARD = preload("res://src/ui/gameplay/CuratedGameplayBoard.gd")

var checks := 0
var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _build_api_like_docx_lesson() -> Dictionary:
	var levels: Array = []
	for path in SERVICE.BUSINESS_DRAFTS:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("levels") is Array:
			levels.append_array(parsed.levels)
	return {
		"id": "lesson-business-letters-docx-test",
		"lesson_id": "lesson-business-letters-docx-test",
		"format": "syntaxtiles_classic_lesson",
		"schema_version": 1,
		"lesson_version": 1,
		"status": "draft",
		"title": "Business Letters (sentences.docx • 20 Levels)",
		"subject": "Grade 7 English — Business Letters",
		"gradeLevel": "Grade 7",
		"teacherName": "SYNTAXTILES Official Corpus",
		"description": "All 20 exercises from sentences.docx",
		"visibility": "public",
		"accessCode": "STX-BIZ20",
		"mapId": "emerald-meadows",
		"levelCount": levels.size(),
		"mediaType": "none",
		"mediaUrl": "",
		"mediaTitle": "",
		"settings": {
			"round_seconds": 150,
			"map_id": "emerald-meadows",
			"level_count": levels.size(),
		},
		"levels": levels,
	}


func _run() -> void:
	var raw := _build_api_like_docx_lesson()
	var test_id := str(raw.lesson_id)
	var test_base := "user://test_downloaded_classic_" + str(Time.get_ticks_usec())

	_check(CURATED.is_classic_lesson(raw), "API docx lesson should be detected as classic format")
	var normalized := CURATED.normalize_lesson(raw)
	_check(str(normalized.get("format", "")) == "syntaxtiles_classic_lesson", "normalize_lesson must preserve syntaxtiles_classic_lesson format")
	_check(int(normalized.get("schema_version", 0)) == 1, "normalize_lesson must preserve schema_version 1")
	_check(int(normalized.get("settings", {}).get("round_seconds", 0)) == 150, "normalize_lesson must preserve round_seconds")
	_check(not normalized.has("mapId"), "normalize_lesson must not keep top-level mapId on classic lesson")
	_check(normalized.get("levels", []).size() == 20, "normalize_lesson must keep all 20 docx levels")

	var diags: Array[String] = VALIDATOR.new().validate(normalized, false)
	_check(diags.is_empty(), "normalized classic lesson must pass structural ContentValidator: " + ", ".join(diags))

	var student = SERVICE.new(test_base)
	student.load_all()
	var imp: Dictionary = student.import_curated_lesson(raw)
	_check(imp.get("ok", false), "import_curated_lesson must succeed for classic API lesson")
	_check(CURATED.is_downloaded(test_id), "classic API lesson must be saved offline")
	_check(not student.is_active_curated(), "downloaded classic lesson must NOT be treated as curated UI")

	var states_res: Dictionary = student.level_states()
	_check(states_res.get("ok", false) and states_res.data.size() == 20, "level_states must expose all 20 classic levels")
	_check(bool(states_res.data[0].unlocked) and bool(states_res.data[0].current), "level 1 must start unlocked and current")

	# Verify AdventureMap uses the default 30-level Emerald Meadows layout (not curated map)
	var map = MAP.instantiate()
	root.add_child(map)
	map.size = Vector2(390, 844)
	map.setup(student.active(), states_res.data, student.settings)
	await process_frame
	_check(not map._is_curated_map, "AdventureMap must use default 30-level map layout, not curated map")
	_check(map._node_centers.size() == 30, "AdventureMap must render 30 default level nodes (20 active + 10 upcoming)")
	_check(map._active_map_id == "emerald-meadows", "AdventureMap must use emerald-meadows map")
	map.queue_free()

	# Verify Boot launches default GameplayBoard (not CuratedGameplayBoard)
	var boot = BOOT.instantiate()
	root.add_child(boot)
	await process_frame
	boot.student = student
	boot.screen_router.setup(student)
	boot._start_level(str(states_res.data[0].level_id))
	await process_frame
	_check(is_instance_valid(boot._gameplay), "Boot must instantiate gameplay board for downloaded classic lesson")
	_check(not (boot._gameplay is CURATED_BOARD), "Boot must use default GameplayBoard UI, not CuratedGameplayBoard")
	_check(boot._gameplay.has_method("start_lesson"), "Gameplay board must be classic GameplayBoard")
	boot.queue_free()

	# Clean up downloaded test lesson so user://curated_lessons stays clean
	student.remove_curated_lesson(test_id)
	_check(not CURATED.is_downloaded(test_id), "cleanup must remove temporary test lesson")

	if failures.is_empty():
		print("DOWNLOADED CLASSIC LESSON PASS: %d checks passed." % checks)
		quit(0)
	else:
		for f in failures:
			push_error("FAIL: " + f)
		print("DOWNLOADED CLASSIC LESSON FAIL: %d/%d failed." % [failures.size(), checks])
		quit(1)
