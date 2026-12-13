extends SceneTree

const DIALOG = preload("res://src/ui/gameplay/JustificationDialog.tscn")
const ANSWERS = preload("res://src/domain/AnswerValidator.gd")
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var dialog = DIALOG.instantiate()
	root.add_child(dialog)
	var question := {"question": "Development question", "choices": [{"id": "right", "text": "Correct"}, {"id": "wrong-1", "text": "Wrong one"}, {"id": "wrong-2", "text": "Wrong two"}], "correct_choice_id": "right"}
	var original := question.duplicate(true)
	var positions := {}
	dialog._rng.seed = 4122026
	for iteration in range(60):
		dialog.present(question, true)
		var letters := {}
		for id in ["right", "wrong-1", "wrong-2"]:
			letters[id] = dialog._choice_nodes[id].choice_letter
		positions[letters.right] = true
		check(letters.values().size() == 3 and letters.values().has("A") and letters.values().has("B") and letters.values().has("C"), "each choice has a distinct visible letter")
		check(ANSWERS.new().check_justification(question, "right").correct and not ANSWERS.new().check_justification(question, "wrong-1").correct, "grading uses IDs after shuffling")
	check(positions.has("A") and positions.has("B") and positions.has("C"), "correct choice can appear in all three positions")
	check(question == original, "shuffling does not alter authored question or answer key")
	var old_letters := {}
	for id in dialog._choice_nodes: old_letters[id] = dialog._choice_nodes[id].choice_letter
	var sent := []
	dialog.choice_submitted.connect(func(id: String) -> void: sent.append(id))
	dialog._choice_nodes["wrong-1"].button_pressed = true
	dialog._submit_choice()
	dialog.show_feedback(false, "Try again")
	var new_letters := {}
	for id in dialog._choice_nodes: new_letters[id] = dialog._choice_nodes[id].choice_letter
	check(sent == ["wrong-1"] and old_letters == new_letters, "incorrect retry retains order and submits the selected stable ID")
	dialog._choice_nodes["right"].button_pressed = true
	dialog._submit_choice()
	check(sent == ["wrong-1", "right"], "correct retry submits the correct stable ID")
	dialog.queue_free()
	for failure in failures: push_error("FAIL: " + failure)
	print("Justification shuffle: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures.append(label)
