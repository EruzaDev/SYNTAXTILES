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
	var matched: Array = []
	for candidate in candidates:
		if actual == _canonical(candidate):
			correct = true
			matched = candidate
			break
	var remaining := _canonical(assignments)
	var item_results: Array = []
	var reference: Array = matched if correct else expected
	for item in reference:
		var key: String = _canonical([item])[0]
		var index := remaining.find(key)
		item_results.append({"id": item.get("id", ""), "correct": index >= 0})
		if index >= 0: remaining.remove_at(index)
	return {"correct": correct, "correction": expected.duplicate(true), "item_results": item_results, "extra_count": remaining.size()}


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
			result.append(JSON.stringify([item.get("scope_id"), item.get("role"), item.get("ranges")]))
	result.sort()
	return result


func _reviewed(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in ["reviewer", "date", "version"]:
		if not value.get(key) is String or value[key].strip_edges().is_empty(): return false
	return true
