extends RefCounted

const ROLES := ["S", "V", "O", "C", "A"]
const STRUCTURES := ["simple", "compound", "complex", "compound_complex"]
const ID_PATTERN := "^[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$"


func validate(lesson: Variant, publish: bool = false) -> Array[String]:
	var errors: Array[String] = []
	if not lesson is Dictionary:
		return ["lesson must be an object"]
	if lesson.get("schema_version") != 1:
		errors.append("unsupported schema_version")
	var ids := {}
	_check_id(lesson.get("lesson_id"), "lesson_id", ids, errors)
	if not lesson.get("lesson_version") is float and not lesson.get("lesson_version") is int:
		errors.append("lesson_version must be an integer")
	elif int(lesson.lesson_version) < 1 or float(lesson.lesson_version) != float(int(lesson.lesson_version)):
		errors.append("lesson_version must be a positive integer")
	if not _nonempty(lesson.get("title")):
		errors.append("missing lesson title")
	if not lesson.get("settings") is Dictionary:
		errors.append("missing settings")
	else:
		var seconds: Variant = lesson.settings.get("round_seconds")
		if not _integer(seconds) or seconds < 1 or seconds > 86400:
			errors.append("invalid round_seconds")
		var scoring: Variant = lesson.settings.get("scoring", {})
		if not scoring is Dictionary: errors.append("invalid scoring policy")
		else:
			for key in ["stage_points", "justification_points", "completion_bonus", "unlock_points"]:
				if scoring.has(key) and (not _integer(scoring[key]) or scoring[key] < 0 or scoring[key] > 100000): errors.append("invalid " + key)
			if scoring.has("star_thresholds"):
				var thresholds: Variant = scoring.star_thresholds
				if not thresholds is Array or thresholds.size() != 3: errors.append("invalid star_thresholds")
				else:
					var previous := -1
					for threshold in thresholds:
						if not _integer(threshold) or threshold < 0 or threshold > 100000 or threshold <= previous:
							errors.append("invalid star_thresholds")
							break
						previous = int(threshold)
		var timer_policy: Variant = lesson.settings.get("timer_policy", {})
		if not timer_policy is Dictionary: errors.append("invalid timer_policy")
		else:
			for key in ["pause_on_pause", "pause_in_background"]:
				if timer_policy.has(key) and not timer_policy[key] is bool: errors.append("invalid " + key)
		var anchors: Variant = lesson.settings.get("map_anchor_points", [])
		if not anchors is Array: errors.append("invalid map_anchor_points")
		else:
			for anchor in anchors:
				if not anchor is Array or anchor.size() != 2:
					errors.append("invalid map_anchor_points")
					break
				var valid := true
				for coordinate in anchor:
					if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)) or coordinate < 0 or coordinate > 1: valid = false
				if not valid:
					errors.append("invalid map_anchor_points")
					break
	var levels: Variant = lesson.get("levels")
	if not levels is Array or levels.is_empty():
		errors.append("missing levels")
		return errors
	for level in levels:
		if not level is Dictionary:
			errors.append("level must be an object")
			continue
		_check_id(level.get("level_id"), "level_id", ids, errors)
		var exercises: Variant = level.get("exercises")
		if not exercises is Array or exercises.is_empty():
			errors.append("missing exercises")
			continue
		for exercise in exercises:
			_validate_exercise(exercise, ids, errors, publish)
	if publish and (lesson.get("status") != "approved" or not _reviewed(lesson.get("review")) or lesson.get("reviewed_content_sha256") != review_hash(lesson)):
		errors.append("lesson approval required")
	return errors


func _validate_exercise(ex: Variant, ids: Dictionary, errors: Array[String], publish: bool) -> void:
	if not ex is Dictionary:
		errors.append("exercise must be an object")
		return
	_check_id(ex.get("exercise_id"), "exercise_id", ids, errors)
	var sentence: Variant = ex.get("sentence")
	var tokens: Variant = ex.get("tokens")
	if not _nonempty(sentence) or not tokens is Array or tokens.is_empty():
		errors.append("missing sentence or tokens")
		return
	var last_end := 0
	for token in tokens:
		if not token is Dictionary:
			errors.append("invalid token")
			continue
		_check_id(token.get("id"), "token id", ids, errors)
		var start: Variant = token.get("start")
		var end: Variant = token.get("end")
		if not _integer(start) or not _integer(end) or start < last_end or end <= start or end > sentence.length():
			errors.append("invalid token offsets")
			continue
		if not sentence.substr(last_end, int(start) - last_end).strip_edges().is_empty() or sentence.substr(int(start), int(end - start)) != token.get("text"):
			errors.append("token text/offset mismatch")
		last_end = int(end)
	if not sentence.substr(last_end).strip_edges().is_empty():
		errors.append("tokens do not cover sentence")
	var scopes: Variant = ex.get("scopes")
	var scope_map := {}
	if not scopes is Array or scopes.is_empty():
		errors.append("missing scopes")
		return
	var independent := 0
	var dependent := 0
	for scope in scopes:
		if not scope is Dictionary:
			errors.append("invalid scope")
			continue
		_check_id(scope.get("id"), "scope id", ids, errors)
		if scope.get("id") is String:
			scope_map[scope.id] = scope
		_check_ranges(scope.get("ranges"), tokens.size(), errors)
		if scope.get("kind") not in ["independent", "dependent", "phrase"]:
			errors.append("invalid scope kind")
		if not scope.get("finite", true) is bool: errors.append("invalid scope finite flag")
		if scope.get("finite", true) == true:
			if scope.get("kind") == "independent": independent += 1
			if scope.get("kind") == "dependent": dependent += 1
	for scope in scopes:
		if not scope is Dictionary: continue
		var parent: Variant = scope.get("parent_id", "")
		if parent is String and not parent.is_empty() and scope_map.has(parent) and not _inside(scope.get("ranges"), scope_map[parent].get("ranges")):
			errors.append("child scope outside parent")
		var visited := {}
		while parent != "":
			if not parent is String or not scope_map.has(parent) or visited.has(parent) or parent == scope.get("id"):
				errors.append("invalid or cyclic scope parent")
				break
			visited[parent] = true
			parent = scope_map[parent].get("parent_id", "")
	if independent == 0:
		errors.append("complete sentence requires independent clause")
	var classification := "both" if dependent > 0 else "independent"
	if ex.get("clause_answer") != classification:
		errors.append("inconsistent clause classification")
	var structure := "simple"
	if independent > 1 and dependent > 0: structure = "compound_complex"
	elif independent > 1: structure = "compound"
	elif dependent > 0: structure = "complex"
	if ex.get("structure") not in STRUCTURES or ex.get("structure") != structure:
		errors.append("inconsistent sentence structure")
	var components: Variant = ex.get("components")
	if not components is Array or components.is_empty():
		errors.append("missing components")
	else:
		var component_keys := {}
		for component in components:
			if not component is Dictionary:
				errors.append("invalid component")
				continue
			_check_id(component.get("id"), "component id", ids, errors)
			if component.get("role") not in ROLES or not scope_map.has(component.get("scope_id")):
				errors.append("invalid component role or scope")
			_check_ranges(component.get("ranges"), tokens.size(), errors)
			if scope_map.has(component.get("scope_id")) and not _inside(component.get("ranges"), scope_map[component.scope_id].get("ranges")):
				errors.append("component outside scope")
			var key := JSON.stringify([component.get("scope_id"), component.get("role"), component.get("ranges")])
			if component_keys.has(key): errors.append("duplicate component assignment")
			component_keys[key] = true
	var alternatives: Variant = ex.get("component_alternatives", [])
	if not alternatives is Array:
		errors.append("invalid alternatives")
	else:
		for alternative in alternatives:
			if not alternative is Dictionary or not alternative.get("assignments") is Array or alternative.assignments.is_empty():
				errors.append("invalid alternative assignments")
				continue
			if alternative.get("approved") != true or not _reviewed(alternative.get("review")) or alternative.get("reviewed_content_sha256") != review_hash(alternative):
				errors.append("alternative approval required")
			for assignment in alternative.assignments:
				if not assignment is Dictionary:
					errors.append("invalid alternative assignment")
					continue
				if assignment.get("role") not in ROLES or not scope_map.has(assignment.get("scope_id")):
					errors.append("invalid alternative role or scope")
				_check_ranges(assignment.get("ranges"), tokens.size(), errors)
				if scope_map.has(assignment.get("scope_id")) and not _inside(assignment.get("ranges"), scope_map[assignment.scope_id].get("ranges")):
					errors.append("alternative outside scope")
	var questions: Variant = ex.get("justifications")
	if not questions is Array or questions.size() != 3:
		errors.append("three justifications required")
	else:
		var stages := {}
		for question in questions:
			if not question is Dictionary:
				errors.append("invalid justification")
				continue
			_check_id(question.get("id"), "question id", ids, errors)
			var stage: Variant = question.get("stage")
			if not _integer(stage) or stage < 1 or stage > 3 or stages.has(stage): errors.append("invalid justification stage")
			stages[stage] = true
			if not _nonempty(question.get("question")) or not _nonempty(question.get("explanation")) or not _nonempty(question.get("hint")):
				errors.append("incomplete justification")
			var choices: Variant = question.get("choices")
			var found := false
			if choices is Array and choices.size() >= 2:
				for choice in choices:
					if not choice is Dictionary:
						errors.append("invalid choice")
						continue
					_check_id(choice.get("id"), "choice id", ids, errors)
					if not _nonempty(choice.get("text")): errors.append("empty choice")
					if choice.get("id") == question.get("correct_choice_id"): found = true
			if not found: errors.append("missing correct choice")
			if publish and (question.get("approved") != true or not _reviewed(question.get("review")) or question.get("reviewed_content_sha256") != review_hash(question)): errors.append("justification approval required")
	var issues: Variant = ex.get("review_issues", [])
	if not issues is Array: errors.append("invalid review issues")
	if publish and (ex.get("approved") != true or not _reviewed(ex.get("review")) or not issues is Array or not issues.is_empty() or ex.get("reviewed_sentence_sha256") != sentence.sha256_text() or ex.get("reviewed_content_sha256") != review_hash(ex)):
		errors.append("exercise review required")


func _check_ranges(ranges: Variant, count: int, errors: Array[String]) -> void:
	if not ranges is Array or ranges.is_empty():
		errors.append("missing ranges")
		return
	var previous := -1
	for segment in ranges:
		if not segment is Array or segment.size() != 2:
			errors.append("invalid range")
			continue
		if not _integer(segment[0]) or not _integer(segment[1]) or segment[0] < 0 or segment[0] < previous or segment[0] >= segment[1] or segment[1] > count:
			errors.append("invalid range")
			continue
		previous = int(segment[1])


func _check_id(value: Variant, label: String, ids: Dictionary, errors: Array[String]) -> void:
	var regex := RegEx.new()
	regex.compile(ID_PATTERN)
	if not value is String or regex.search(value) == null:
		errors.append("invalid " + label)
	elif ids.has(value):
		errors.append("duplicate id: " + value)
	else:
		ids[value] = true


func _inside(inner: Variant, outer: Variant) -> bool:
	if not inner is Array or not outer is Array or inner.is_empty() or outer.is_empty(): return false
	for segment in inner:
		if not segment is Array or segment.size() != 2 or not _integer(segment[0]) or not _integer(segment[1]): return false
		var contained := false
		for boundary in outer:
			if boundary is Array and boundary.size() == 2 and _integer(boundary[0]) and _integer(boundary[1]) and segment[0] >= boundary[0] and segment[1] <= boundary[1]: contained = true
		if not contained: return false
	return true


func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value))


func _nonempty(value: Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()


func _reviewed(value: Variant) -> bool:
	return value is Dictionary and _nonempty(value.get("reviewer")) and _nonempty(value.get("date")) and _nonempty(value.get("version"))


func review_hash(value: Variant) -> String:
	return JSON.stringify(_review_content(value), "", true).sha256_text()


func _review_content(value: Variant) -> Variant:
	if value is Dictionary:
		var copy := {}
		for key in value:
			if key not in ["review", "approved", "reviewed_content_sha256", "reviewed_sentence_sha256"]:
				copy[key] = _review_content(value[key])
		return copy
	if value is Array:
		var copy: Array = []
		for item in value: copy.append(_review_content(item))
		return copy
	return value
