extends Label

func set_remaining(seconds: float) -> void:
	var total := maxi(0, ceili(seconds))
	text = "%02d:%02d" % [total / 60, total % 60]
