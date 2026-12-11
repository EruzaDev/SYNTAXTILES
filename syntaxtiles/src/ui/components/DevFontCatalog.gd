extends RefCounted

## Debug-only helper for comparing body-text fonts from res://assets/fonts/ and
## the repository's top-level res/ folder without shipping them in release builds.

const DEFAULT_BODY_FONT := preload("res://assets/fonts/Mochibop.ttf")
const META_FONT := "syntaxtiles_dev_body_font"
const META_NAME := "syntaxtiles_dev_body_font_name"


static func current_body_font() -> Font:
	if OS.is_debug_build() and Engine.has_meta(META_FONT):
		var chosen = Engine.get_meta(META_FONT)
		if chosen is Font:
			return chosen
		if chosen == null:
			return ThemeDB.fallback_font
	return DEFAULT_BODY_FONT


static func current_font_name() -> String:
	if OS.is_debug_build() and Engine.has_meta(META_NAME):
		return str(Engine.get_meta(META_NAME))
	return "Mochibop"


static func select_entry(entry: Dictionary) -> void:
	if not OS.is_debug_build():
		return
	Engine.set_meta(META_NAME, str(entry.get("name", "KidsKomik")))
	var path := str(entry.get("path", ""))
	if path.is_empty():
		Engine.set_meta(META_FONT, null)
		return
	if path.begins_with("res://"):
		var loaded = load(path)
		Engine.set_meta(META_FONT, loaded if loaded is Font else DEFAULT_BODY_FONT)
		return
	var ff := FontFile.new()
	if ff.load_dynamic_font(path) == OK:
		Engine.set_meta(META_FONT, ff)
	else:
		Engine.set_meta(META_FONT, DEFAULT_BODY_FONT)


static func discover() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var seen := {}
	if not OS.is_debug_build():
		return entries

	# 1. Bundled fonts in res://assets/fonts/
	_scan_dir("res://assets/fonts", entries, seen)

	# 2. Extra test fonts dropped into the repo's top-level res/ folder
	var external_root := ProjectSettings.globalize_path("res://../res")
	if DirAccess.dir_exists_absolute(external_root):
		_scan_abs_dir(external_root, entries, seen)

	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.name).naturalnocasecmp_to(str(b.name)) < 0)
	entries.append({"name": "Default (Godot Sans)", "path": ""})
	return entries


static func _scan_dir(dir_path: String, out: Array[Dictionary], seen: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir():
			var lower := fname.to_lower()
			if lower.ends_with(".ttf") or lower.ends_with(".otf"):
				var base := fname.get_basename()
				var key := base.to_lower().replace(" ", "").replace("-", "").replace("_", "")
				if not seen.has(key):
					seen[key] = true
					out.append({"name": base, "path": dir_path.path_join(fname)})
		fname = dir.get_next()
	dir.list_dir_end()


static func _scan_abs_dir(abs_path: String, out: Array[Dictionary], seen: Dictionary) -> void:
	var dir := DirAccess.open(abs_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if fname.begins_with("."):
			fname = dir.get_next()
			continue
		var full := abs_path.path_join(fname)
		if dir.current_is_dir():
			_scan_abs_dir(full, out, seen)
		else:
			var lower := fname.to_lower()
			if lower.ends_with(".ttf") or lower.ends_with(".otf"):
				var base := fname.get_basename()
				var key := base.to_lower().replace(" ", "").replace("-", "").replace("_", "").replace("demo", "")
				if not seen.has(key):
					seen[key] = true
					out.append({"name": base, "path": full})
		fname = dir.get_next()
	dir.list_dir_end()
