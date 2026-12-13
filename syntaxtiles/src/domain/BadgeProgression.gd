extends RefCounted

## Badges are awarded per lesson from persisted progress. Stored award IDs
## remain earned if a lesson later changes; legacy progress can still derive them.
const PROGRESSION = preload("res://src/domain/StudentProgression.gd")
const CATALOG_PATH := "res://data/rewards/badges.json"
const RULES := ["first_completion", "lesson_completion", "mastery"]


static func catalog() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	if not data is Dictionary or data.get("schema_version") != 1 or not data.get("badges") is Array: return []
	var result := []
	var ids := {}
	for item in data.badges:
		if not item is Dictionary: return []
		if not item.get("id") is String or item.id.is_empty() or ids.has(item.id): return []
		if not item.get("title") is String or not item.get("description") is String or not item.get("icon") is String: return []
		if item.get("rule") not in RULES: return []
		ids[item.id] = true
		result.append(item.duplicate(true))
	return result


static func evaluate(lesson: Dictionary, progress: Dictionary) -> Array:
	var states: Array = PROGRESSION.levels(lesson, progress)
	var completed := 0
	var mastered := 0
	for state in states:
		if state.completed: completed += 1
		if state.mastered: mastered += 1
	var result := catalog()
	var persisted: Array = progress.get("earned_badges", []) if progress.get("earned_badges", []) is Array else []
	for badge in result:
		match badge.rule:
			"first_completion": badge.earned = completed > 0
			"lesson_completion": badge.earned = not states.is_empty() and completed == states.size()
			"mastery": badge.earned = mastered > 0
		badge.earned = badge.earned or badge.id in persisted
	return result
