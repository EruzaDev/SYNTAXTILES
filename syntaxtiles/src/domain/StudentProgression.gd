extends RefCounted

## Progress is derived from stable lesson/level/exercise IDs, never map nodes.
static func levels(lesson: Dictionary, progress: Dictionary) -> Array:
	var result := []
	var unlocked := true
	var current_found := false
	var saved_levels: Dictionary = progress.get("levels", {})
	for level in lesson.get("levels", []):
		var saved: Dictionary = saved_levels.get(level.level_id, {})
		var exercises: Dictionary = saved.get("exercises", {})
		var all_complete: bool = not level.exercises.is_empty()
		var all_pass: bool = all_complete
		var all_mastered: bool = all_complete
		var next_exercise := ""
		for ex in level.exercises:
			var record: Dictionary = exercises.get(ex.exercise_id, {})
			# Phase 05's level-only saves are meaningful for single-exercise levels.
			if level.exercises.size() == 1 and saved.has("unlocked_next"):
				record = record.duplicate(true)
				record.completed = true
				record.unlocked_next = bool(record.get("unlocked_next", false)) or bool(saved.unlocked_next)
				record.best_stars = maxi(int(record.get("best_stars", 0)), int(saved.get("best_stars", 0)))
			if not record.get("completed", false): all_complete = false
			if int(record.get("best_stars", 0)) < 3: all_mastered = false
			if not record.get("unlocked_next", false):
				all_pass = false
				if next_exercise.is_empty(): next_exercise = ex.exercise_id
		if next_exercise.is_empty() and not level.exercises.is_empty(): next_exercise = level.exercises[0].exercise_id
		var current: bool = unlocked and not all_pass and not current_found
		if current: current_found = true
		result.append({"level_id": level.level_id, "unlocked": unlocked, "completed": all_complete, "mastered": all_complete and all_mastered, "stars": int(saved.get("best_stars", 0)), "best_points": int(saved.get("best_points", 0)), "current": current, "exercise_id": next_exercise})
		unlocked = unlocked and all_pass
	if not current_found and not result.is_empty():
		for i in range(result.size() - 1, -1, -1):
			if result[i].unlocked:
				result[i].current = true
				break
	return result
