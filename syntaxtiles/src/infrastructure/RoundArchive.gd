extends RefCounted

const STORE = preload("res://src/infrastructure/VersionedStore.gd")
var _store

func _init(base: String = "user://store") -> void:
	_store = STORE.new(base)


## The attempt is written before the idempotent progress index. A failed index
## write can be retried with the same immutable record without granting twice.
func save(attempt: Dictionary, outcome: Dictionary, unlock_at: int) -> Dictionary:
	var id: String = attempt.get("attempt_id", "")
	var existing: Dictionary = _store.read("attempts", id)
	if existing.ok:
		var normalized: Variant = JSON.parse_string(JSON.stringify({"attempt": attempt, "outcome": outcome, "unlock_at": unlock_at}))
		if JSON.stringify(existing.data, "", true) != JSON.stringify(normalized, "", true):
			return {"ok": false, "error": "attempt ID already used"}
	elif existing.get("error") != "not found": return existing
	else:
		var written: Dictionary = _store.write("attempts", id, {"attempt": attempt, "outcome": outcome, "unlock_at": unlock_at})
		if not written.ok: return written
	if attempt.get("status") != "completed": return {"ok": true}
	var progress: Dictionary = _store.read("progress", attempt.lesson_id)
	if not progress.ok and progress.get("error") != "not found": return progress
	var data: Dictionary = progress.get("data", {"schema_version": 1, "levels": {}, "processed_attempts": []})
	if data.get("schema_version") != 1 or not data.get("levels") is Dictionary or not data.get("processed_attempts") is Array:
		return {"ok": false, "error": "invalid progress data"}
	if id in data.processed_attempts: return {"ok": true}
	var level: Variant = data.levels.get(attempt.level_id, {"best_points": 0, "best_stars": 0, "unlocked_next": false, "rewards": []})
	if not level is Dictionary: return {"ok": false, "error": "invalid level progress"}
	if not level.get("best_points") is int and not level.get("best_points") is float: return {"ok": false, "error": "invalid level progress"}
	if not level.get("best_stars") is int and not level.get("best_stars") is float: return {"ok": false, "error": "invalid level progress"}
	if not level.get("unlocked_next") is bool or not level.get("rewards") is Array: return {"ok": false, "error": "invalid level progress"}
	level.best_points = maxi(int(level.best_points), int(outcome.points))
	level.best_stars = maxi(int(level.best_stars), int(outcome.stars))
	level.unlocked_next = bool(level.unlocked_next) or int(outcome.points) >= unlock_at
	if not level.get("exercises", {}) is Dictionary or not attempt.get("exercise_id") is String: return {"ok": false, "error": "invalid exercise progress"}
	var exercises: Dictionary = level.get("exercises", {})
	var exercise: Variant = exercises.get(attempt.exercise_id, {"completed": false, "best_points": 0, "best_stars": 0, "unlocked_next": false})
	if not exercise is Dictionary or not exercise.get("completed") is bool or not exercise.get("unlocked_next") is bool: return {"ok": false, "error": "invalid exercise progress"}
	if not (exercise.get("best_points") is int or exercise.get("best_points") is float) or not (exercise.get("best_stars") is int or exercise.get("best_stars") is float): return {"ok": false, "error": "invalid exercise progress"}
	exercise.completed = true
	exercise.best_points = maxi(int(exercise.best_points), int(outcome.points))
	exercise.best_stars = maxi(int(exercise.best_stars), int(outcome.stars))
	exercise.unlocked_next = bool(exercise.unlocked_next) or int(outcome.points) >= unlock_at
	exercises[attempt.exercise_id] = exercise
	level.exercises = exercises
	for star in range(1, int(outcome.stars) + 1):
		var reward := "star-%d" % star
		if reward not in level.rewards: level.rewards.append(reward)
	data.levels[attempt.level_id] = level
	data.processed_attempts.append(id)
	return _store.write("progress", attempt.lesson_id, data)


func is_next_unlocked(lesson_id: String, level_id: String) -> bool:
	var progress: Dictionary = _store.read("progress", lesson_id)
	if not progress.ok or not progress.data.get("levels") is Dictionary: return false
	var level: Variant = progress.data.levels.get(level_id, {})
	return level is Dictionary and level.get("unlocked_next", false) == true


## Reapply completed records if the process stopped between the two writes.
func reconcile() -> Dictionary:
	var dir := DirAccess.open(_store._base.path_join("attempts"))
	if dir == null: return {"ok": true}
	var ids := {}
	for file in dir.get_files():
		if file.ends_with(".0.json") or file.ends_with(".1.json"):
			ids[file.substr(0, file.length() - 7)] = true
	for id in ids:
		var record: Dictionary = _store.read("attempts", id)
		if not record.ok: return record
		var data: Dictionary = record.data
		if not data.has("unlock_at"): continue # Earlier attempt formats are not auto-migrated.
		if not data.get("attempt") is Dictionary or not data.get("outcome") is Dictionary or not (data.get("unlock_at") is int or data.get("unlock_at") is float):
			return {"ok": false, "error": "invalid attempt data"}
		if data.attempt.get("attempt_id") != id or not data.attempt.get("lesson_id") is String or not data.attempt.get("level_id") is String:
			return {"ok": false, "error": "invalid attempt data"}
		if not (data.outcome.get("points") is int or data.outcome.get("points") is float) or not (data.outcome.get("stars") is int or data.outcome.get("stars") is float):
			return {"ok": false, "error": "invalid outcome data"}
		if data.attempt.get("status") == "completed":
			var result := save(data.attempt, data.outcome, int(data.unlock_at))
			if not result.ok: return result
	return {"ok": true}
