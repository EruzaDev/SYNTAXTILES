extends RefCounted

const AnswerValidator = preload("res://src/domain/AnswerValidator.gd")
const ContentValidator = preload("res://src/domain/ContentValidator.gd")

var _validator = AnswerValidator.new()
var _exercise: Dictionary = {}
var _attempt: Dictionary = {}
var _state := "uninitialized"
var _stage := 0


func start(lesson: Dictionary, level_id: String, exercise_id: String, attempt_id: String, preview: bool = false) -> Dictionary:
	if _state != "uninitialized": return _error("already started")
	if not ContentValidator.new().validate(lesson, not preview).is_empty(): return _error("invalid or unapproved lesson")
	var regex := RegEx.new()
	regex.compile("^[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$")
	if regex.search(attempt_id) == null: return _error("invalid attempt id")
	for level in lesson.levels:
		if level.level_id != level_id: continue
		for ex in level.exercises:
			if ex.exercise_id == exercise_id: _exercise = ex.duplicate(true)
	if _exercise.is_empty(): return _error("exercise not found")
	_attempt = {"schema_version": 1, "attempt_id": attempt_id, "lesson_id": lesson.lesson_id, "lesson_version": lesson.lesson_version, "level_id": level_id, "exercise_id": exercise_id, "status": "active", "stages": []}
	_stage = 1
	_state = "answer"
	return _result()


func submit_answer(answer: Variant) -> Dictionary:
	if _state != "answer": return _error("answer not accepted in this state")
	if _stage == 1 and answer is String and answer not in ["independent", "dependent", "both"]: return _error("unknown clause choice")
	if _stage == 3 and answer is String and answer not in ["simple", "compound", "complex", "compound_complex"]: return _error("unknown structure choice")
	var checked: Dictionary
	if _stage == 1 and answer is String: checked = _validator.check_clause(_exercise, answer)
	elif _stage == 2 and answer is Array: checked = _validator.check_components(_exercise, answer)
	elif _stage == 3 and answer is String: checked = _validator.check_structure(_exercise, answer)
	else: return _error("invalid answer type")
	var original: Variant = answer.duplicate(true) if answer is Array else answer
	_attempt.stages.append({"stage": _stage, "original": original, "correct": checked.correct, "correction": checked.correction, "item_results": checked.get("item_results", []), "submission_results": checked.get("submission_results", []), "extra_count": checked.get("extra_count", 0), "justification_attempts": []})
	_state = "justification"
	return _result({"feedback": checked.duplicate(true)})


func submit_justification(choice_id: String) -> Dictionary:
	if _state != "justification": return _error("justification not accepted in this state")
	var question: Dictionary = {}
	for q in _exercise.justifications:
		if int(q.stage) == _stage: question = q
	var feedback: Dictionary = _validator.check_justification(question, choice_id)
	if not feedback.valid: return _error("unknown choice")
	_attempt.stages[-1].justification_attempts.append({"choice_id": choice_id, "correct": feedback.correct})
	if feedback.correct:
		if _stage == 3: _state = "review"
		else:
			_stage += 1
			_state = "answer"
	return _result({"feedback": feedback})


func finalize() -> Dictionary:
	if _state != "review": return _error("round cannot be finalized")
	_state = "completed"
	_attempt.status = "completed"
	return _result()


func interrupt(status: String) -> Dictionary:
	if _state not in ["answer", "justification", "review"]: return _error("round is not active")
	if status not in ["timed_out", "abandoned"]: return _error("invalid interruption")
	_state = status
	_attempt.status = status
	return _result()


func record_elapsed(seconds: float, remaining_seconds: float) -> void:
	if _state in ["answer", "justification", "review"]:
		_attempt["elapsed_seconds"] = maxf(0.0, seconds)
		_attempt["remaining_seconds"] = maxf(0.0, remaining_seconds)


func snapshot() -> Dictionary:
	return {"state": _state, "stage": _stage, "exercise": _exercise.duplicate(true), "attempt": _attempt.duplicate(true)}


func _result(extra: Dictionary = {}) -> Dictionary:
	var result := {"ok": true, "state": _state, "stage": _stage}
	result.merge(extra)
	return result


func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message, "state": _state, "stage": _stage}
