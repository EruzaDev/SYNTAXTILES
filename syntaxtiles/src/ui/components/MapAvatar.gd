class_name MapAvatar
extends Control

const STYLE := preload("res://src/ui/components/GameStyle.gd")
const SFX := preload("res://src/ui/components/SfxPlayer.gd")

const MALE_PARTS := {
	"head": preload("res://assets/characters/rig_male/head.png"),
	"helmet": preload("res://assets/characters/rig_male/helmet.png"),
	"helmet_visor": preload("res://assets/characters/rig_male/helmet_visor.png"),
	"cape_back": preload("res://assets/characters/rig_male/cape_back.png"),
	"sword": preload("res://assets/characters/rig_male/sword.png"),
	"torso": preload("res://assets/characters/rig_male/torso.png"),
	"arm_l_upper": preload("res://assets/characters/rig_male/arm_l_upper.png"),
	"arm_l_lower": preload("res://assets/characters/rig_male/arm_l_lower.png"),
	"arm_r_upper": preload("res://assets/characters/rig_male/arm_r_upper.png"),
	"arm_r_lower": preload("res://assets/characters/rig_male/arm_r_lower.png"),
	"leg_l_upper": preload("res://assets/characters/rig_male/leg_l_upper.png"),
	"leg_l_lower": preload("res://assets/characters/rig_male/leg_l_lower.png"),
	"leg_r_upper": preload("res://assets/characters/rig_male/leg_r_upper.png"),
	"leg_r_lower": preload("res://assets/characters/rig_male/leg_r_lower.png"),
	"shield": preload("res://assets/characters/rig_male/shield.png"),
}

const FEMALE_PARTS := {
	"head": preload("res://assets/characters/rig_female/head.png"),
	"hair": preload("res://assets/characters/rig_female/hair.png"),
	"hair_bangs": preload("res://assets/characters/rig_female/hair_bangs.png"),
	"hat": preload("res://assets/characters/rig_female/hat.png"),
	"hat_front": preload("res://assets/characters/rig_female/hat_front.png"),
	"torso": preload("res://assets/characters/rig_female/torso.png"),
	"cape_back": preload("res://assets/characters/rig_female/cape_back.png"),
	"arm_l_upper": preload("res://assets/characters/rig_female/arm_l_upper.png"),
	"arm_l_lower": preload("res://assets/characters/rig_female/arm_l_lower.png"),
	"arm_r_upper": preload("res://assets/characters/rig_female/arm_r_upper.png"),
	"arm_r_lower": preload("res://assets/characters/rig_female/arm_r_lower.png"),
	"leg_l_upper": preload("res://assets/characters/rig_female/leg_l_upper.png"),
	"leg_l_lower": preload("res://assets/characters/rig_female/leg_l_lower.png"),
	"leg_r_upper": preload("res://assets/characters/rig_female/leg_r_upper.png"),
	"leg_r_lower": preload("res://assets/characters/rig_female/leg_r_lower.png"),
}

# Reference rig height in local pixels (feet at y = 0, top of plume/hat around y = -680)
const RIG_REF_HEIGHT := 720.0
# Parts were simplified & downscaled by 0.42x to match map resolution; compensate sprite scale
const TEX_RES_SCALE := 1.0 / 0.42

var _gender: String = "male"
var _display_name: String = ""
var _walking: bool = false
var _facing: float = 1.0
var _elapsed: float = 0.0
var _walk_phase: float = 0.0
var _step_dust_timer: float = 0.0
var _dust_puffs: Array[Dictionary] = []

var _rig_root: Node2D
var _joints: Dictionary = {}
var _name_badge: PanelContainer
var _name_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_rebuild_rig()


func _build_ui() -> void:
	if is_instance_valid(_rig_root):
		return
	_rig_root = Node2D.new()
	_rig_root.name = "RigRoot"
	add_child(_rig_root)

	_name_badge = PanelContainer.new()
	_name_badge.name = "NameBadge"
	_name_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.18, 0.09, 0.04, 0.84)
	badge_style.border_color = Color("f6d57a")
	badge_style.set_border_width_all(2)
	badge_style.set_corner_radius_all(10)
	badge_style.content_margin_left = 8
	badge_style.content_margin_right = 8
	badge_style.content_margin_top = 2
	badge_style.content_margin_bottom = 2
	_name_badge.add_theme_stylebox_override("panel", badge_style)
	add_child(_name_badge)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_override("font", STYLE.TITLE_FONT)
	_name_label.add_theme_font_size_override("font_size", 11)
	_name_label.add_theme_color_override("font_color", Color("fff6dc"))
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_badge.add_child(_name_label)
	_name_label.text = _display_name
	_name_badge.visible = not _display_name.is_empty()
	_sync_layout()


func set_avatar(gender: String, display_name: String = "") -> void:
	var next_gender := "female" if gender.to_lower() == "female" else "male"
	var changed := next_gender != _gender
	_gender = next_gender
	_display_name = display_name.strip_edges()
	if is_instance_valid(_rig_root):
		if changed or _joints.is_empty():
			_rebuild_rig()
		_name_label.text = _display_name
		_name_badge.visible = not _display_name.is_empty()
		_sync_layout()


func set_walking(walking: bool, dir_x: float = 0.0) -> void:
	_walking = walking
	if absf(dir_x) > 0.08:
		_facing = -1.0 if dir_x < 0.0 else 1.0


func set_avatar_size(dim: float) -> void:
	size = Vector2(dim, dim)
	custom_minimum_size = Vector2(dim, dim)
	_sync_layout()


func _make_sprite(tex: Texture2D, pivot_norm: Vector2, s: float = 1.0, z: int = 0) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tsz := tex.get_size()
	sp.offset = Vector2(-pivot_norm.x * tsz.x, -pivot_norm.y * tsz.y)
	var final_s := s * TEX_RES_SCALE
	sp.scale = Vector2(final_s, final_s)
	sp.z_index = z
	return sp


func _make_joint(parent: Node2D, jname: String, pos: Vector2, z: int = 0) -> Node2D:
	var j := Node2D.new()
	j.name = jname
	j.position = pos
	j.z_index = z
	parent.add_child(j)
	_joints[jname] = j
	return j


func _rebuild_rig() -> void:
	if not is_instance_valid(_rig_root):
		return
	for c in _rig_root.get_children():
		_rig_root.remove_child(c)
		c.queue_free()
	_joints.clear()

	if _gender == "female":
		_build_female_rig()
	else:
		_build_male_rig()
	_apply_pose(0.0)
	_sync_layout()


func _build_male_rig() -> void:
	var p := MALE_PARTS
	var body := _make_joint(_rig_root, "Torso", Vector2(0.0, -252.0), 0)

	# 1. Back arm (right side)
	var ar_s := _make_joint(body, "ArmR_Shoulder", Vector2(68.0, -58.0), -2)
	ar_s.add_child(_make_sprite(p.arm_r_upper, Vector2(0.36, 0.22), 0.96, 1))
	var ar_e := _make_joint(ar_s, "ArmR_Elbow", Vector2(16.0, 66.0), 0)
	ar_e.add_child(_make_sprite(p.arm_r_lower, Vector2(0.28, 0.16), 0.96, 1))

	# 2. Right leg (back hip + knee, tucked snugly under cuirass)
	var lr_h := _make_joint(body, "LegR_Hip", Vector2(40.0, 82.0), -2)
	lr_h.add_child(_make_sprite(p.leg_r_upper, Vector2(0.45, 0.18), 0.96, 1))
	var lr_k := _make_joint(lr_h, "LegR_Knee", Vector2(6.0, 70.0), 0)
	lr_k.add_child(_make_sprite(p.leg_r_lower, Vector2(0.42, 0.16), 0.96, 0))

	# 3. Left leg (front hip + knee)
	var ll_h := _make_joint(body, "LegL_Hip", Vector2(-40.0, 82.0), -1)
	ll_h.add_child(_make_sprite(p.leg_l_upper, Vector2(0.55, 0.18), 0.96, 1))
	var ll_k := _make_joint(ll_h, "LegL_Knee", Vector2(-4.0, 70.0), 0)
	ll_k.add_child(_make_sprite(p.leg_l_lower, Vector2(0.55, 0.16), 0.96, 0))

	# 4. Torso cuirass
	body.add_child(_make_sprite(p.torso, Vector2(0.50, 0.50), 1.0, 1))

	# 5. Head + snugly pushed-back 2-layer Helmet (clean silhouette without extra clutter)
	var head := _make_joint(body, "Head", Vector2(0.0, -104.0), 2)
	var helm_back := _make_sprite(p.helmet, Vector2(0.50, 0.62), 1.00, 0)
	helm_back.position = Vector2(-18.0, -156.0)
	head.add_child(helm_back)
	head.add_child(_make_sprite(p.head, Vector2(0.52, 0.90), 1.06, 1))
	var helm_front := _make_sprite(p.helmet_visor, Vector2(0.50, 0.62), 1.00, 2)
	helm_front.position = Vector2(-18.0, -156.0)
	head.add_child(helm_front)

	# 6. Front arm (left side)
	var al_s := _make_joint(body, "ArmL_Shoulder", Vector2(-70.0, -58.0), 3)
	al_s.add_child(_make_sprite(p.arm_l_upper, Vector2(0.62, 0.22), 0.96, 1))
	var al_e := _make_joint(al_s, "ArmL_Elbow", Vector2(-12.0, 66.0), 0)
	al_e.add_child(_make_sprite(p.arm_l_lower, Vector2(0.62, 0.14), 0.96, 0))


func _build_female_rig() -> void:
	var p := FEMALE_PARTS
	var body := _make_joint(_rig_root, "Torso", Vector2(0.0, -258.0), 0)

	# 1. Legs tucked cleanly under robe hem
	var lr_h := _make_joint(body, "LegR_Hip", Vector2(34.0, 82.0), -2)
	lr_h.add_child(_make_sprite(p.leg_r_upper, Vector2(0.50, 0.16), 0.94, 1))
	var lr_k := _make_joint(lr_h, "LegR_Knee", Vector2(2.0, 66.0), 0)
	lr_k.add_child(_make_sprite(p.leg_r_lower, Vector2(0.50, 0.14), 0.94, 0))

	var ll_h := _make_joint(body, "LegL_Hip", Vector2(-34.0, 82.0), -1)
	ll_h.add_child(_make_sprite(p.leg_l_upper, Vector2(0.50, 0.16), 0.94, 1))
	var ll_k := _make_joint(ll_h, "LegL_Knee", Vector2(-2.0, 66.0), 0)
	ll_k.add_child(_make_sprite(p.leg_l_lower, Vector2(0.58, 0.14), 0.94, 0))

	# 2. Right arm (open hand)
	var ar_s := _make_joint(body, "ArmR_Shoulder", Vector2(54.0, -76.0), -1)
	ar_s.add_child(_make_sprite(p.arm_r_upper, Vector2(0.30, 0.22), 0.95, 1))
	var ar_e := _make_joint(ar_s, "ArmR_Elbow", Vector2(22.0, 48.0), 0)
	ar_e.add_child(_make_sprite(p.arm_r_lower, Vector2(0.20, 0.22), 0.95, 0))

	# 3. Mage robe torso (clean without extra back cape clutter)
	body.add_child(_make_sprite(p.torso, Vector2(0.50, 0.50), 1.0, 1))

	# 4. Left arm + Star Staff
	var al_s := _make_joint(body, "ArmL_Shoulder", Vector2(-54.0, -76.0), 2)
	al_s.add_child(_make_sprite(p.arm_l_upper, Vector2(0.72, 0.22), 0.95, 1))
	var al_e := _make_joint(al_s, "ArmL_Elbow", Vector2(-22.0, 48.0), 0)
	al_e.add_child(_make_sprite(p.arm_l_lower, Vector2(0.85, 0.45), 0.92, 0))

	# 5. Head + 2-layer Hair (braids behind cheeks, bangs on forehead) + 2-layer Witch Hat
	var head := _make_joint(body, "Head", Vector2(0.0, -134.0), 3)
	var hat_back := _make_sprite(p.hat, Vector2(0.50, 0.68), 0.96, 0)
	hat_back.position = Vector2(10.0, -196.0)
	head.add_child(hat_back)
	var hair_back := _make_sprite(p.hair, Vector2(0.50, 0.55), 1.06, 1)
	hair_back.position = Vector2(0.0, -112.0)
	head.add_child(hair_back)
	head.add_child(_make_sprite(p.head, Vector2(0.50, 0.92), 1.08, 2))
	var bangs_front := _make_sprite(p.hair_bangs, Vector2(0.50, 0.55), 1.06, 3)
	bangs_front.position = Vector2(0.0, -112.0)
	head.add_child(bangs_front)
	var hat_front := _make_sprite(p.hat_front, Vector2(0.50, 0.68), 0.96, 4)
	hat_front.position = Vector2(10.0, -196.0)
	head.add_child(hat_front)


func _effective_facing() -> float:
	# Female sheet boots/pose face left by default (-X), male faces right (+X)
	var base_dir := -1.0 if _gender == "female" else 1.0
	return _facing * base_dir


func _sync_layout() -> void:
	if not is_instance_valid(_rig_root):
		return
	var w := maxf(size.x, 48.0)
	var h := maxf(size.y, 48.0)
	var rig_scale := (h * 0.95) / RIG_REF_HEIGHT
	_rig_root.position = Vector2(w * 0.5, h * 0.94)
	_rig_root.scale = Vector2(rig_scale * _effective_facing(), rig_scale)
	if is_instance_valid(_name_badge):
		var bw := clampf(float(_display_name.length()) * 7.5 + 22.0, 56.0, 140.0)
		_name_badge.size = Vector2(bw, 22.0)
		_name_badge.position = Vector2((w - bw) * 0.5, -34.0)


func _apply_pose(delta: float) -> void:
	if _joints.is_empty():
		return
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	var base_y := -258.0 if _gender == "female" else -252.0
	var torso: Node2D = _joints.get("Torso")
	var cape: Node2D = _joints.get("Cape")
	var head: Node2D = _joints.get("Head")
	var ll_h: Node2D = _joints.get("LegL_Hip")
	var ll_k: Node2D = _joints.get("LegL_Knee")
	var lr_h: Node2D = _joints.get("LegR_Hip")
	var lr_k: Node2D = _joints.get("LegR_Knee")
	var al_s: Node2D = _joints.get("ArmL_Shoulder")
	var al_e: Node2D = _joints.get("ArmL_Elbow")
	var ar_s: Node2D = _joints.get("ArmR_Shoulder")
	var ar_e: Node2D = _joints.get("ArmR_Elbow")

	if reduced:
		torso.position.y = base_y
		torso.rotation_degrees = 0.0
		head.rotation_degrees = 0.0
		if is_instance_valid(cape):
			cape.rotation_degrees = 0.0
		ll_h.rotation_degrees = 0.0
		ll_k.rotation_degrees = 0.0
		lr_h.rotation_degrees = 0.0
		lr_k.rotation_degrees = 0.0
		al_s.rotation_degrees = 4.0
		al_e.rotation_degrees = -6.0
		ar_s.rotation_degrees = -4.0
		ar_e.rotation_degrees = -6.0
		return

	if _walking:
		_walk_phase += delta * 9.5
		var s := sin(_walk_phase)
		var c := cos(_walk_phase)
		torso.position.y = base_y - absf(s) * 18.0
		torso.rotation_degrees = s * 3.5
		ll_h.rotation_degrees = s * 28.0
		ll_k.rotation_degrees = maxf(0.0, -c) * 32.0
		lr_h.rotation_degrees = -s * 28.0
		lr_k.rotation_degrees = maxf(0.0, c) * 32.0
		var staff_damp := 0.60 if _gender == "female" else 1.0
		al_s.rotation_degrees = -s * 24.0 * staff_damp + 4.0
		al_e.rotation_degrees = -absf(s) * 12.0 * staff_damp - 6.0
		ar_s.rotation_degrees = s * 24.0 - 4.0
		ar_e.rotation_degrees = (-absf(s) * 14.0 - 8.0) if _gender == "male" else (absf(s) * 12.0 + 4.0)
		head.rotation_degrees = -s * 3.0
		if is_instance_valid(cape):
			cape.rotation_degrees = -s * 10.0 + 4.0
	else:
		var breath := sin(_elapsed * 2.6)
		var sway := sin(_elapsed * 1.45)
		torso.position.y = base_y - breath * 6.0
		torso.rotation_degrees = sway * 1.6
		head.rotation_degrees = sin(_elapsed * 1.45 - 0.6) * 2.6
		if is_instance_valid(cape):
			cape.rotation_degrees = sin(_elapsed * 2.2 - 0.9) * 4.0
		ll_h.rotation_degrees = -sway * 1.2
		ll_k.rotation_degrees = maxf(0.0, breath) * 1.8
		lr_h.rotation_degrees = -sway * 1.2
		lr_k.rotation_degrees = maxf(0.0, breath) * 1.8
		al_s.rotation_degrees = 5.0 + breath * 3.2
		al_e.rotation_degrees = -6.0 - breath * 2.8
		ar_s.rotation_degrees = -5.0 - breath * 3.2
		ar_e.rotation_degrees = (-6.0 + breath * 2.8) if _gender == "male" else (4.0 + breath * 2.8)


func _process(delta: float) -> void:
	if not is_instance_valid(_rig_root):
		return
	var reduced := bool(Engine.get_meta("syntaxtiles_reduced_motion", false))
	var w := maxf(size.x, 48.0)
	var h := maxf(size.y, 48.0)
	var rig_scale := (h * 0.95) / RIG_REF_HEIGHT
	_rig_root.scale = Vector2(rig_scale * _effective_facing(), rig_scale)

	if reduced:
		_apply_pose(0.0)
		_dust_puffs.clear()
		queue_redraw()
		return

	_elapsed += delta
	_apply_pose(delta)

	if _walking:
		var s := w / 68.0
		_step_dust_timer += delta
		if _step_dust_timer >= 0.18:
			_step_dust_timer = 0.0
			SFX.play(self, "walk_step", 0.09)
			_dust_puffs.append({
				"pos": Vector2(w * 0.5 - _facing * 8.0 * s, h * 0.94),
				"vel": Vector2(-_facing * (14.0 + randf() * 10.0) * s, -(8.0 + randf() * 8.0) * s),
				"life": 0.0,
				"max_life": 0.42,
				"radius": (3.0 + randf() * 2.0) * s,
			})

	var kept: Array[Dictionary] = []
	for puff in _dust_puffs:
		puff.life = float(puff.life) + delta
		if float(puff.life) < float(puff.max_life):
			puff.pos = Vector2(puff.pos) + Vector2(puff.vel) * delta
			kept.append(puff)
	_dust_puffs = kept
	queue_redraw()


func _draw() -> void:
	var w := maxf(size.x, 48.0)
	var h := maxf(size.y, 48.0)
	var s := w / 68.0
	var bounce := 1.0 - (absf(sin(_walk_phase)) * 0.14 if _walking else 0.0)

	# Soft elliptical ground shadow under boots
	var shadow_center := Vector2(w * 0.5, h * 0.94)
	var rx := 18.0 * s * bounce
	var ry := 6.0 * s * bounce
	var pts := PackedVector2Array()
	for i in range(18):
		var a := TAU * float(i) / 18.0
		pts.append(shadow_center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(0.10, 0.06, 0.02, 0.34 * bounce))

	# Footstep dust puffs while walking
	for puff in _dust_puffs:
		var t: float = float(puff.life) / maxf(float(puff.max_life), 0.01)
		var alpha := (1.0 - t) * 0.55
		var r := float(puff.radius) * (1.0 + t * 0.9)
		draw_circle(Vector2(puff.pos), r, Color(0.96, 0.92, 0.80, alpha))
