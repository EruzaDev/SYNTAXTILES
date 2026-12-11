extends RefCounted

## Godot reconstruction of the Stitch walnut/parchment and recessed materials.
## Colors and depth come from Design/stitch/syntaxtiles_design_system.md.
const TITLE_FONT := preload("res://assets/fonts/MatchaBlock.otf")
const DEV_FONTS := preload("res://src/ui/components/DevFontCatalog.gd")


static func body_font() -> Font:
	return DEV_FONTS.current_body_font()


static func app_theme() -> Theme:
	var t := Theme.new()
	t.default_font = TITLE_FONT
	return t


static func style_texture_button(button: TextureButton, variant: String = "emerald") -> void:
	button.texture_normal = null
	button.texture_pressed = null
	button.texture_hover = null
	var patch := button.get_node_or_null("SvgSkin") as NinePatchRect
	if patch == null:
		patch = NinePatchRect.new()
		patch.name = "SvgSkin"
		patch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		patch.patch_margin_left = 22
		patch.patch_margin_right = 22
		patch.patch_margin_top = 14
		patch.patch_margin_bottom = 18
		patch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(patch)
		button.move_child(patch, 0)
	patch.texture = load("res://assets/ui_svg/btn_%s.svg" % variant)
	var lbl := button.get_node_or_null("Label") as Label
	if lbl != null:
		lbl.offset_bottom = -5
		lbl.add_theme_font_override("font", TITLE_FONT)
		if variant == "gold" or variant == "parchment":
			lbl.add_theme_color_override("font_color", Color("261005"))
			lbl.add_theme_constant_override("outline_size", 0)
		elif variant == "emerald":
			lbl.add_theme_color_override("font_color", Color("fff9e6"))
			lbl.add_theme_color_override("font_outline_color", Color("072b14"))
			lbl.add_theme_constant_override("outline_size", 4)
		else:
			lbl.add_theme_color_override("font_color", Color("fff6dc"))
			lbl.add_theme_color_override("font_outline_color", Color("1f0b03"))
			lbl.add_theme_constant_override("outline_size", 4)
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


static func svg_button(variant: String = "emerald", state: String = "normal") -> StyleBoxTexture:
	var path := "res://assets/ui_svg/btn_%s.svg" % variant
	var s := StyleBoxTexture.new()
	s.texture = load(path)
	s.texture_margin_left = 22
	s.texture_margin_right = 22
	s.texture_margin_top = 14
	s.texture_margin_bottom = 18
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 9 if state != "pressed" else 11
	s.content_margin_bottom = 13 if state != "pressed" else 11
	if state == "hover":
		s.modulate_color = Color(1.07, 1.07, 1.07, 1.0)
	elif state == "pressed":
		s.modulate_color = Color(0.92, 0.92, 0.92, 1.0)
	return s


static func svg_frame(which: String = "top", pad_x: int = 10, pad_y: int = 8) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui_svg/frame_%s.svg" % which)
	s.texture_margin_left = 26
	s.texture_margin_right = 26
	s.texture_margin_top = 16
	s.texture_margin_bottom = 20
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y + 4
	return s


static func svg_plaque(pad_x: int = 40, pad_y: int = 22) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui_svg/plaque_parchment.svg")
	s.texture_margin_left = 44
	s.texture_margin_right = 44
	s.texture_margin_top = 40
	s.texture_margin_bottom = 42
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y + 8
	s.content_margin_bottom = pad_y + 10
	return s


static func svg_plaque_header(pad_x: int = 24, pad_y: int = 8) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui_svg/plaque_header.svg")
	s.texture_margin_left = 20
	s.texture_margin_right = 20
	s.texture_margin_top = 12
	s.texture_margin_bottom = 14
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y + 4
	return s
