extends RefCounted

## Godot reconstruction of the Stitch walnut/parchment and recessed materials.
## Colors and depth come from Design/stitch/syntaxtiles_design_system.md.
static func wood(padding: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("6e4423")
	s.border_color = Color("4a2b13")
	s.border_width_left = 3
	s.border_width_top = 2
	s.border_width_right = 3
	s.border_width_bottom = 7
	s.set_corner_radius_all(18)
	s.shadow_color = Color(0, 0, 0, 0.30)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = padding
	s.content_margin_right = padding
	s.content_margin_top = padding
	s.content_margin_bottom = padding + 3
	return s


static func parchment(padding: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("faf3e0")
	s.border_color = Color("d6ccb4")
	s.set_border_width_all(2)
	s.set_corner_radius_all(13)
	s.content_margin_left = padding
	s.content_margin_right = padding
	s.content_margin_top = padding
	s.content_margin_bottom = padding
	return s


static func wood_pill() -> StyleBoxFlat:
	var s := wood(8)
	s.set_corner_radius_all(22)
	s.border_width_bottom = 4
	s.shadow_size = 4
	return s


static func reasoning(selected: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("fff3ce") if selected else Color("fffbf0")
	s.border_color = Color("f59e0b") if selected else Color("d6ccb4")
	s.set_border_width_all(2)
	s.border_width_bottom = 5
	s.set_corner_radius_all(7)
	s.shadow_color = Color(0.18, 0.12, 0.05, 0.22)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 3)
	return s


static func toggle(enabled: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("15803d") if enabled else Color("1f2d3d")
	s.border_color = Color("166534") if enabled else Color("141f2b")
	s.set_border_width_all(1)
	s.border_width_bottom = 4
	s.set_corner_radius_all(20)
	s.content_margin_left = 10
	s.content_margin_right = 10
	return s
