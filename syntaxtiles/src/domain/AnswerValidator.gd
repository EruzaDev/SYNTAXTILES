extends RefCounted

const ContentValidator = preload("res://src/domain/ContentValidator.gd")

## Inputs and results are plain dictionaries/arrays, independent of scenes.
func check_clause(exercise: Dictionary, answer: String) -> Dictionary:
	return {"correct": answer == exercise.get("clause_answer"), "correction": exercise.get("clause_answer")}


func check_structure(exercise: Dictionary, answer: String) -> Dictionary:
	return {"correct": answer == exercise.get("structure"), "correction": exercise.get("structure")}


func check_components(exercise: Dictionary, assignments: Array) -> Dictionary:
	var expected: Array = exercise.get("components", [])
	var candidates: Array = [expected]
	for alternative in exercise.get("component_alternatives", []):
		if alternative is Dictionary and alternative.get("approved") == true and _reviewed(alternative.get("review")) and alternative.get("assignments") is Array and alternative.get("reviewed_content_sha256") == ContentValidator.new().review_hash(alternative):
			candidates.append(alternative.assignments)
	var actual := _canonical(assignments)
	var correct := false
	var reference: Array = expected
	var best_matches := -1
	for candidate in candidates:
		var remaining_candidate := _canonical(candidate)
		var matches := 0
		for key in actual:
			var index := remaining_candidate.find(key)
			if index >= 0:
				matches += 1
				remaining_candidate.remove_at(index)
		if matches > best_matches:
			best_matches = matches
			reference = candidate
		if actual == _canonical(candidate):
			correct = true
			reference = candidate
			break
	var unmatched := _canonical(reference)
	var submission_results: Array = []
	for assignment in assignments:
		var key: String = _canonical([assignment])[0]
		var index := unmatched.find(key)
		submission_results.append(index >= 0)
		if index >= 0: unmatched.remove_at(index)
	var remaining := _canonical(assignments)
	var item_results: Array = []
	for item in reference:
		var key: String = _canonical([item])[0]
		var index := remaining.find(key)
		item_results.append({"id": item.get("id", ""), "correct": index >= 0})
		if index >= 0: remaining.remove_at(index)
	return {"correct": correct, "correction": reference.duplicate(true), "item_results": item_results, "submission_results": submission_results, "extra_count": remaining.size()}


func check_justification(question: Dictionary, choice_id: String) -> Dictionary:
	var valid := false
	for choice in question.get("choices", []):
		if choice is Dictionary and choice.get("id") == choice_id: valid = true
	return {"valid": valid, "correct": valid and choice_id == question.get("correct_choice_id"), "hint": question.get("hint", "")}


func _canonical(assignments: Array) -> Array:
	var result: Array = []
	for item in assignments:
		if not item is Dictionary:
			result.append("INVALID")
		else:
			var ranges: Variant = item.get("ranges")
			var normalized: Array = []
			if not ranges is Array:
				result.append("INVALID")
				continue
			var valid := true
			for segment in ranges:
				if not segment is Array or segment.size() != 2:
					valid = false
					break
				var start: Variant = segment[0]
				var end: Variant = segment[1]
				if not (start is int or start is float) or not (end is int or end is float) or not is_finite(float(start)) or not is_finite(float(end)) or float(start) != floor(float(start)) or float(end) != floor(float(end)):
					valid = false
					break
				normalized.append([int(start), int(end)])
			result.append(JSON.stringify([item.get("scope_id"), item.get("role"), normalized]) if valid else "INVALID")
	result.sort()
	return result


func _reviewed(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in ["reviewer", "date", "version"]:
		if not value.get(key) is String or value[key].strip_edges().is_empty(): return false
	return true
