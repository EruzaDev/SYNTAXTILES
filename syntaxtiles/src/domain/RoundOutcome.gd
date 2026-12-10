extends RefCounted

## Scores only original answers and the first reason; correction never earns credit.
static func calculate(attempt: Dictionary, policy: Dictionary) -> Dictionary:
	var stage_points := maxi(0, int(policy.get("stage_points", 20)))
	var reason_points := maxi(0, int(policy.get("justification_points", 10)))
	var bonus := maxi(0, int(policy.get("completion_bonus", 10)))
	var points := 0
	var correct := 0
	for stage in attempt.get("stages", []):
		if stage.get("correct", false):
			correct += 1
			points += stage_points
		var reasons: Array = stage.get("justification_attempts", [])
		if not reasons.is_empty() and reasons[0].get("correct", false): points += reason_points
	if attempt.get("status") == "completed": points += bonus
	var thresholds: Array = policy.get("star_thresholds", [50, 70, 90])
	var stars := 0
	if attempt.get("status") == "completed":
		for threshold in thresholds:
			if points >= int(threshold): stars += 1
	return {"points": points, "stars": stars, "accuracy": float(correct) / 3.0, "correct_stages": correct, "elapsed_seconds": attempt.get("elapsed_seconds", 0.0), "complete": attempt.get("status") == "completed"}
