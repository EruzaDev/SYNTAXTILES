extends RefCounted

const ROLES := ["S", "V", "O", "C", "A"]
var _tokens: Array = []
var _scopes: Dictionary = {}
var _ids: Dictionary = {}
var scope_id := ""
var anchor := -1
var selection: Array = []
var pending_segments: Array = []
var assignments: Array = []
var _history: Array = []
var _next_id := 1


func _init(exercise: Dictionary) -> void:
	_tokens = exercise.get("tokens", []).duplicate(true)
	for index in range(_tokens.size()): _ids[_tokens[index].id] = index
	for scope in exercise.get("scopes", []): _scopes[scope.id] = scope.duplicate(true)
	if not exercise.get("scopes", []).is_empty(): scope_id = exercise.scopes[0].id


func set_scope(id: String) -> bool:
	if not _scopes.has(id): return false
	scope_id = id
	anchor = -1
	selection = []
	pending_segments = []
	return true


func select_token(token_id: String) -> bool:
	if not _ids.has(token_id): return false
	var index: int = _ids[token_id]
	if not _in_scope(index, index + 1): return false
	if anchor < 0 or (not selection.is_empty() and selection[1] - selection[0] > 1):
		anchor = index
		selection = [index, index + 1]
	else:
		var start := mini(anchor, index)
		var end := maxi(anchor, index) + 1
		if not _in_scope(start, end): return false
		selection = [start, end]
	return true


func add_segment() -> bool:
	if selection.is_empty(): return false
	pending_segments.append(selection.duplicate())
	pending_segments = _merged_ranges(pending_segments)
	selection = []
	anchor = -1
	return true


func selected_ranges() -> Array:
	var ranges := pending_segments.duplicate(true)
	if not selection.is_empty(): ranges.append(selection.duplicate())
	return _merged_ranges(ranges)


func place(role: String, target_token: String, move_id: String = "") -> Dictionary:
	if role not in ROLES or not _ids.has(target_token): return {"ok": false, "error": "invalid target or role"}
	var target: int = _ids[target_token]
	var ranges := selected_ranges()
	if ranges.is_empty(): ranges = [[target, target + 1]]
	else:
		var target_selected := false
		for span in ranges:
			if target >= span[0] and target < span[1]: target_selected = true
		if not target_selected: return {"ok": false, "error": "drop must land on the selected words"}
	for span in ranges:
		if not _in_scope(span[0], span[1]): return {"ok": false, "error": "outside selected scope"}
	var moving: Dictionary = {}
	if not move_id.is_empty():
		for item in assignments:
			if item.id == move_id: moving = item
		if moving.is_empty(): return {"ok": false, "error": "unknown placement"}
	for item in assignments:
		if item.id == move_id or item.scope_id != scope_id: continue
		if item.ranges != ranges:
			for old in item.ranges:
				for span in ranges:
					if span[0] < old[1] and old[0] < span[1]: return {"ok": false, "error": "overlapping placement in this scope"}
	_save_history()
	var next: Array = []
	for item in assignments:
		if item.id == move_id: continue
		if item.scope_id == scope_id and item.ranges == ranges: continue
		next.append(item)
	var id := move_id
	if id.is_empty():
		id = "placement-%d" % _next_id
		_next_id += 1
	next.append({"id": id, "scope_id": scope_id, "role": role, "ranges": ranges.duplicate(true)})
	assignments = next
	anchor = -1
	selection = []
	pending_segments = []
	return {"ok": true, "id": id}


func remove(id: String) -> bool:
	for index in range(assignments.size()):
		if assignments[index].id == id:
			_save_history()
			assignments.remove_at(index)
			return true
	return false


func reset() -> void:
	if not assignments.is_empty(): _save_history()
	assignments = []
	anchor = -1
	selection = []
	pending_segments = []


func undo() -> bool:
	if _history.is_empty(): return false
	assignments = _history.pop_back()
	anchor = -1
	selection = []
	pending_segments = []
	return true


func token_in_scope(index: int) -> bool:
	return _in_scope(index, index + 1)


func _in_scope(start: int, end: int) -> bool:
	if not _scopes.has(scope_id): return false
	for segment in _scopes[scope_id].ranges:
		if start >= int(segment[0]) and end <= int(segment[1]): return true
	return false


func _save_history() -> void:
	_history.append(assignments.duplicate(true))


func _merged_ranges(ranges: Array) -> Array:
	var sorted := ranges.duplicate(true)
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var merged: Array = []
	for span in sorted:
		if not merged.is_empty() and span[0] <= merged[-1][1]:
			merged[-1][1] = maxi(merged[-1][1], span[1])
		else: merged.append(span.duplicate())
	return merged
