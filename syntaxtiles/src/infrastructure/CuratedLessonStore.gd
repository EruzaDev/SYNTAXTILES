extends RefCounted

## Manages teacher-curated lessons fetched from SYNTAXTILES Lesson Maker
## (public Lessons Corner & secret code + password private lessons),
## offline caching, 6-map road anchors, and per-level star progress.

const DEFAULT_SERVER_URL := "https://syntaxtiles-lesson-maker.onrender.com"
const CONFIG_PATH := "user://curated_config.json"
const LESSONS_DIR := "user://curated_lessons"
const PROGRESS_DIR := "user://curated_progress"

const MAP_NAMES := {
	"emerald-meadows": "Emerald Meadows",
	"enchanted-forest": "Enchanted Forest",
	"tropical-ruins": "Tropical Ruins",
	"frostpeak-kingdom": "Frostpeak Kingdom",
	"golden-oasis": "Golden Oasis",
	"sugarshire": "Sugarshire",
}

const MAP_TEXTURES := {
	"emerald-meadows": "res://assets/level_map/background_levels.jpeg",
	"enchanted-forest": "res://assets/level_map/map_enchanted_forest.webp",
	"tropical-ruins": "res://assets/level_map/map_tropical_ruins.webp",
	"frostpeak-kingdom": "res://assets/level_map/map_frostpeak_kingdom.webp",
	"golden-oasis": "res://assets/level_map/map_golden_oasis.webp",
	"sugarshire": "res://assets/level_map/map_sugarshire.webp",
}

const MAP_ROADS := {
	"emerald-meadows": [
		[0.53, 0.968], [0.55, 0.958], [0.54, 0.946], [0.46, 0.936], [0.42, 0.926],
		[0.39, 0.914], [0.44, 0.905], [0.55, 0.900], [0.62, 0.894], [0.61, 0.888],
		[0.49, 0.882], [0.37, 0.872], [0.39, 0.862], [0.48, 0.854], [0.56, 0.842],
		[0.64, 0.832], [0.65, 0.818], [0.60, 0.808], [0.52, 0.798], [0.43, 0.788],
		[0.38, 0.778], [0.40, 0.768], [0.49, 0.758], [0.60, 0.742], [0.65, 0.728],
		[0.62, 0.714], [0.51, 0.703], [0.42, 0.688], [0.39, 0.674], [0.43, 0.658],
		[0.55, 0.649], [0.66, 0.638], [0.76, 0.630], [0.81, 0.622], [0.79, 0.614],
		[0.68, 0.602], [0.56, 0.597], [0.44, 0.594], [0.33, 0.591], [0.26, 0.582],
		[0.27, 0.572], [0.36, 0.558], [0.45, 0.548], [0.56, 0.538], [0.62, 0.529],
		[0.61, 0.520], [0.51, 0.506], [0.39, 0.496], [0.32, 0.484], [0.36, 0.468],
		[0.44, 0.461], [0.52, 0.456], [0.61, 0.446], [0.67, 0.436], [0.65, 0.428],
		[0.52, 0.418], [0.40, 0.411], [0.32, 0.402], [0.26, 0.391], [0.31, 0.382],
		[0.40, 0.376], [0.56, 0.367], [0.67, 0.358], [0.68, 0.348], [0.67, 0.334],
		[0.62, 0.322], [0.63, 0.314], [0.60, 0.305], [0.49, 0.292], [0.35, 0.282],
		[0.29, 0.264], [0.30, 0.248], [0.44, 0.237], [0.62, 0.227], [0.70, 0.214],
		[0.74, 0.203], [0.67, 0.194], [0.60, 0.186], [0.44, 0.178], [0.24, 0.172],
		[0.15, 0.163], [0.27, 0.154], [0.39, 0.145], [0.34, 0.132],
	],
	"enchanted-forest": [
		[0.45, 0.975], [0.44, 0.955], [0.55, 0.948], [0.45, 0.930], [0.41, 0.912],
		[0.50, 0.896], [0.60, 0.885], [0.43, 0.870], [0.37, 0.855], [0.50, 0.842],
		[0.63, 0.828], [0.63, 0.812], [0.55, 0.798], [0.40, 0.784], [0.40, 0.768],
		[0.54, 0.752], [0.64, 0.735], [0.58, 0.718], [0.42, 0.700], [0.40, 0.682],
		[0.45, 0.664], [0.60, 0.648], [0.78, 0.634], [0.80, 0.618], [0.62, 0.604],
		[0.37, 0.596], [0.27, 0.584], [0.31, 0.568], [0.39, 0.558], [0.56, 0.545],
		[0.63, 0.530], [0.55, 0.514], [0.36, 0.502], [0.33, 0.486], [0.48, 0.470],
		[0.63, 0.454], [0.64, 0.440], [0.50, 0.426], [0.31, 0.414], [0.27, 0.398],
		[0.39, 0.386], [0.56, 0.374], [0.67, 0.360], [0.68, 0.344], [0.60, 0.328],
		[0.68, 0.310], [0.76, 0.292], [0.72, 0.274], [0.50, 0.274], [0.30, 0.275],
		[0.27, 0.256], [0.42, 0.240], [0.64, 0.228], [0.74, 0.212], [0.68, 0.194],
		[0.58, 0.184], [0.33, 0.180], [0.18, 0.168], [0.30, 0.155], [0.40, 0.140],
		[0.27, 0.125], [0.38, 0.112],
	],
	"tropical-ruins": [
		[0.38, 0.942], [0.52, 0.916], [0.62, 0.892], [0.56, 0.868], [0.55, 0.846],
		[0.62, 0.822], [0.54, 0.802], [0.42, 0.782], [0.37, 0.762], [0.48, 0.746],
		[0.66, 0.730], [0.67, 0.714], [0.45, 0.700], [0.30, 0.684], [0.34, 0.668],
		[0.49, 0.654], [0.68, 0.640], [0.78, 0.624], [0.72, 0.608], [0.46, 0.600],
		[0.28, 0.588], [0.32, 0.568], [0.46, 0.552], [0.60, 0.538], [0.60, 0.522],
		[0.44, 0.506], [0.32, 0.492], [0.35, 0.474], [0.52, 0.460], [0.64, 0.444],
		[0.58, 0.426], [0.34, 0.412], [0.27, 0.396], [0.42, 0.382], [0.62, 0.368],
		[0.68, 0.350], [0.60, 0.334], [0.57, 0.316], [0.72, 0.295], [0.74, 0.275],
		[0.66, 0.254], [0.52, 0.238], [0.67, 0.222], [0.74, 0.204], [0.60, 0.186],
		[0.34, 0.180], [0.18, 0.168], [0.30, 0.154], [0.38, 0.138], [0.25, 0.122],
		[0.37, 0.106],
	],
	"frostpeak-kingdom": [
		[0.46, 0.976], [0.54, 0.954], [0.51, 0.938], [0.42, 0.920], [0.44, 0.902],
		[0.56, 0.888], [0.48, 0.872], [0.38, 0.858], [0.46, 0.842], [0.61, 0.828],
		[0.62, 0.810], [0.53, 0.798], [0.41, 0.784], [0.40, 0.766], [0.52, 0.750],
		[0.63, 0.732], [0.60, 0.712], [0.43, 0.692], [0.38, 0.672], [0.45, 0.654],
		[0.66, 0.638], [0.79, 0.620], [0.72, 0.600], [0.46, 0.594], [0.27, 0.580],
		[0.32, 0.562], [0.46, 0.548], [0.60, 0.534], [0.60, 0.518], [0.44, 0.502],
		[0.32, 0.486], [0.38, 0.468], [0.55, 0.454], [0.64, 0.438], [0.56, 0.422],
		[0.34, 0.408], [0.26, 0.392], [0.40, 0.378], [0.58, 0.364], [0.68, 0.346],
		[0.62, 0.328], [0.59, 0.312], [0.42, 0.294], [0.27, 0.276], [0.27, 0.256],
		[0.42, 0.240], [0.64, 0.226], [0.74, 0.208], [0.64, 0.192], [0.42, 0.184],
		[0.20, 0.172], [0.30, 0.156], [0.36, 0.140], [0.25, 0.124], [0.35, 0.110],
	],
	"golden-oasis": [
		[0.46, 0.976], [0.48, 0.950], [0.64, 0.932], [0.78, 0.914], [0.72, 0.894],
		[0.54, 0.878], [0.54, 0.860], [0.64, 0.840], [0.66, 0.822], [0.50, 0.806],
		[0.38, 0.788], [0.48, 0.768], [0.64, 0.746], [0.64, 0.724], [0.52, 0.706],
		[0.37, 0.688], [0.42, 0.668], [0.60, 0.650], [0.76, 0.630], [0.74, 0.612],
		[0.52, 0.600], [0.28, 0.588], [0.26, 0.570], [0.42, 0.556], [0.58, 0.544],
		[0.64, 0.525], [0.50, 0.502], [0.40, 0.482], [0.54, 0.466], [0.65, 0.446],
		[0.56, 0.428], [0.34, 0.412], [0.26, 0.396], [0.40, 0.380], [0.62, 0.366],
		[0.81, 0.346], [0.80, 0.330], [0.64, 0.314], [0.44, 0.300], [0.24, 0.286],
		[0.24, 0.268], [0.42, 0.252], [0.64, 0.236], [0.76, 0.218], [0.66, 0.198],
		[0.44, 0.188], [0.20, 0.176], [0.26, 0.158], [0.36, 0.142], [0.24, 0.126],
		[0.36, 0.110],
	],
	"sugarshire": [
		[0.44, 0.978], [0.60, 0.962], [0.71, 0.946], [0.66, 0.928], [0.45, 0.910],
		[0.31, 0.892], [0.44, 0.875], [0.59, 0.858], [0.72, 0.838], [0.60, 0.822],
		[0.38, 0.806], [0.32, 0.788], [0.42, 0.770], [0.54, 0.748], [0.53, 0.726],
		[0.35, 0.708], [0.27, 0.688], [0.38, 0.670], [0.60, 0.652], [0.72, 0.632],
		[0.58, 0.614], [0.34, 0.600], [0.28, 0.582], [0.44, 0.564], [0.66, 0.546],
		[0.72, 0.528], [0.56, 0.512], [0.30, 0.498], [0.32, 0.480], [0.52, 0.464],
		[0.64, 0.446], [0.54, 0.426], [0.34, 0.410], [0.28, 0.392], [0.48, 0.374],
		[0.68, 0.356], [0.76, 0.338], [0.68, 0.318], [0.48, 0.304], [0.26, 0.288],
		[0.28, 0.268], [0.48, 0.252], [0.68, 0.236], [0.74, 0.216], [0.60, 0.198],
		[0.36, 0.188], [0.22, 0.172], [0.32, 0.156], [0.40, 0.140],
	],
}


static func _ensure_dirs() -> void:
	DirAccess.make_dir_recursive_absolute(LESSONS_DIR)
	DirAccess.make_dir_recursive_absolute(PROGRESS_DIR)


static func get_server_url() -> String:
	if FileAccess.file_exists(CONFIG_PATH):
		var txt := FileAccess.get_file_as_string(CONFIG_PATH)
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary and not str(parsed.get("server_url", "")).strip_edges().is_empty():
			return str(parsed.get("server_url")).strip_edges().trim_suffix("/")
	return DEFAULT_SERVER_URL


static func set_server_url(url: String) -> void:
	var clean := url.strip_edges().trim_suffix("/")
	if clean.is_empty():
		clean = DEFAULT_SERVER_URL
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"server_url": clean}))


static func compute_anchors(map_id: String, level_count: int) -> Array:
	var road: Array = MAP_ROADS.get(map_id, MAP_ROADS["emerald-meadows"])
	var aspect := 8.0 if map_id == "emerald-meadows" else 6.0
	var n := clampi(level_count, 1, 30)
	var dists: Array[float] = [0.0]
	var total := 0.0
	for i in range(1, road.size()):
		var dx := float(road[i][0]) - float(road[i - 1][0])
		var dy := (float(road[i][1]) - float(road[i - 1][1])) * aspect
		total += sqrt(dx * dx + dy * dy)
		dists.append(total)

	var out: Array = []
	for i in range(n):
		var target := total * 0.5 if n == 1 else (float(i) / float(n - 1)) * total
		out.append(_sample_road(road, dists, target))
	return out


## Returns the exact intermediate normalized road vertices between level seg_idx and seg_idx + 1
## so the dotted cobblestone trail & walking avatar hug every road bend and bridge!
static func road_subpath(map_id: String, level_count: int, seg_idx: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var n := clampi(level_count, 1, 30)
	if n <= 1 or seg_idx < 0 or seg_idx >= n - 1:
		return pts
	var road: Array = MAP_ROADS.get(map_id, MAP_ROADS["emerald-meadows"])
	var aspect := 8.0 if map_id == "emerald-meadows" else 6.0
	var dists: Array[float] = [0.0]
	var total := 0.0
	for i in range(1, road.size()):
		var dx := float(road[i][0]) - float(road[i - 1][0])
		var dy := (float(road[i][1]) - float(road[i - 1][1])) * aspect
		total += sqrt(dx * dx + dy * dy)
		dists.append(total)
	var d_start := (float(seg_idx) / float(n - 1)) * total
	var d_end := (float(seg_idx + 1) / float(n - 1)) * total
	for i in range(road.size()):
		if dists[i] > d_start + 0.005 and dists[i] < d_end - 0.005:
			pts.append(Vector2(float(road[i][0]), float(road[i][1])))
	return pts


static func _sample_road(road: Array, dists: Array[float], target: float) -> Array:
	if target <= 0.0:
		return [float(road[0][0]), float(road[0][1])]
	var last := road.size() - 1
	if target >= dists[last]:
		return [float(road[last][0]), float(road[last][1])]
	for i in range(last):
		if dists[i + 1] >= target:
			var seg := dists[i + 1] - dists[i]
			var t := (target - dists[i]) / seg if seg > 0.0001 else 0.0
			var x := lerpf(float(road[i][0]), float(road[i + 1][0]), t)
			var y := lerpf(float(road[i][1]), float(road[i + 1][1]), t)
			return [snappedf(x, 0.0001), snappedf(y, 0.0001)]
	return [float(road[last][0]), float(road[last][1])]


static func is_classic_lesson(raw: Dictionary) -> bool:
	if str(raw.get("format", "")) == "syntaxtiles_classic_lesson":
		return true
	var levels_arr: Variant = raw.get("levels", [])
	if levels_arr is Array and not levels_arr.is_empty() and levels_arr[0] is Dictionary:
		var first_lvl: Dictionary = levels_arr[0]
		if first_lvl.get("exercises") is Array and not first_lvl.get("exercises").is_empty():
			return true
	return false


static func normalize_lesson(raw: Dictionary) -> Dictionary:
	var lid := str(raw.get("lesson_id", raw.get("id", ""))).strip_edges()
	if lid.is_empty():
		lid = "curated-" + str(Time.get_unix_time_from_system())
	var levels_arr: Array = raw.get("levels", []) if raw.get("levels") is Array else []
	var settings_in: Dictionary = raw.get("settings", {}) if raw.get("settings") is Dictionary else {}
	var map_id := str(settings_in.get("map_id", raw.get("mapId", "emerald-meadows")))
	var level_count := int(settings_in.get("level_count", raw.get("levelCount", maxi(1, levels_arr.size()))))

	var media_in: Dictionary = raw.get("media", {}) if raw.get("media") is Dictionary else {}
	var media_url := str(media_in.get("url", raw.get("mediaUrl", ""))).strip_edges()
	var media_type := str(media_in.get("type", raw.get("mediaType", "none")))
	var media_title := str(media_in.get("title", raw.get("mediaTitle", "")))

	if is_classic_lesson(raw):
		var classic_settings: Dictionary = settings_in.duplicate(true)
		if not classic_settings.has("round_seconds"):
			classic_settings["round_seconds"] = 150
		classic_settings["map_id"] = map_id if not map_id.is_empty() else "emerald-meadows"
		classic_settings["level_count"] = maxi(1, levels_arr.size())
		var classic_out := {
			"schema_version": int(raw.get("schema_version", 1)),
			"format": "syntaxtiles_classic_lesson",
			"lesson_id": lid,
			"lesson_version": maxi(1, int(raw.get("lesson_version", 1))),
			"status": str(raw.get("status", "draft")),
			"title": str(raw.get("title", "Business Letters")),
			"subject": str(raw.get("subject", "Grade 7 English")),
			"grade_level": str(raw.get("grade_level", raw.get("gradeLevel", "Grade 7"))),
			"teacher_name": str(raw.get("teacher_name", raw.get("teacherName", "Teacher"))),
			"description": str(raw.get("description", "")),
			"visibility": str(raw.get("visibility", "public")),
			"access_code": str(raw.get("access_code", raw.get("accessCode", ""))),
			"media": {
				"type": media_type,
				"title": media_title,
				"url": media_url,
			},
			"settings": classic_settings,
			"levels": levels_arr.duplicate(true),
		}
		if raw.has("source_sha256"):
			classic_out["source_sha256"] = str(raw.get("source_sha256", ""))
		if raw.has("review") and raw.get("review") is Dictionary:
			classic_out["review"] = raw.get("review").duplicate(true)
		if raw.has("reviewed_content_sha256"):
			classic_out["reviewed_content_sha256"] = str(raw.get("reviewed_content_sha256", ""))
		return classic_out

	var anchors: Array = settings_in.get("map_anchor_points", []) if settings_in.get("map_anchor_points") is Array else []
	if anchors.size() != maxi(1, levels_arr.size()):
		anchors = compute_anchors(map_id, maxi(1, levels_arr.size()))

	return {
		"format": "syntaxtiles_curated_lesson",
		"lesson_id": lid,
		"lesson_version": 1,
		"status": "approved",
		"title": str(raw.get("title", "Curated Lesson")),
		"subject": str(raw.get("subject", "Grade 7 English")),
		"grade_level": str(raw.get("grade_level", raw.get("gradeLevel", "Grade 7"))),
		"teacher_name": str(raw.get("teacher_name", raw.get("teacherName", "Teacher"))),
		"description": str(raw.get("description", "")),
		"visibility": str(raw.get("visibility", "public")),
		"access_code": str(raw.get("access_code", raw.get("accessCode", ""))),
		"media": {
			"type": media_type,
			"title": media_title,
			"url": media_url,
		},
		"settings": {
			"map_id": map_id,
			"level_count": level_count,
			"map_anchor_points": anchors,
		},
		"levels": levels_arr,
	}


static func save_lesson(raw: Dictionary) -> Dictionary:
	_ensure_dirs()
	var lesson := normalize_lesson(raw)
	var path := LESSONS_DIR.path_join(_safe_filename(str(lesson.lesson_id)) + ".json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {}
	f.store_string(JSON.stringify(lesson))
	return lesson


static func list_downloaded() -> Array:
	_ensure_dirs()
	var out: Array = []
	var d := DirAccess.open(LESSONS_DIR)
	if d == null:
		return out
	for fname in d.get_files():
		if not fname.ends_with(".json"):
			continue
		var txt := FileAccess.get_file_as_string(LESSONS_DIR.path_join(fname))
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			out.append(normalize_lesson(parsed))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.title).naturalnocasecmp_to(str(b.title)) < 0)
	return out


static func load_progress(lesson_id: String) -> Dictionary:
	_ensure_dirs()
	var path := PROGRESS_DIR.path_join(_safe_filename(lesson_id) + ".json")
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func save_level_result(lesson_id: String, level_index: int, stars: int, points: int) -> void:
	_ensure_dirs()
	var data := load_progress(lesson_id)
	var key := str(level_index)
	var prev: Dictionary = data.get(key, {}) if data.get(key) is Dictionary else {}
	data[key] = {
		"completed": true,
		"stars": maxi(int(prev.get("stars", 0)), clampi(stars, 1, 3)),
		"best_points": maxi(int(prev.get("best_points", 0)), points),
	}
	var path := PROGRESS_DIR.path_join(_safe_filename(lesson_id) + ".json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


static func build_level_states(lesson: Dictionary) -> Array:
	var levels: Array = lesson.get("levels", [])
	var prog := load_progress(str(lesson.get("lesson_id", "")))
	var states: Array = []
	var found_current := false
	for i in range(levels.size()):
		var lvl: Dictionary = levels[i] if levels[i] is Dictionary else {}
		var lid := str(lvl.get("id", "curated-lvl-%d" % (i + 1)))
		var p: Dictionary = prog.get(str(i), {}) if prog.get(str(i)) is Dictionary else {}
		var completed := bool(p.get("completed", false))
		var stars := int(p.get("stars", 0))
		var prev_done := i == 0 or bool((prog.get(str(i - 1), {}) if prog.get(str(i - 1)) is Dictionary else {}).get("completed", false))
		var unlocked := prev_done or completed
		var is_current := false
		if unlocked and not completed and not found_current:
			is_current = true
			found_current = true
		states.append({
			"level_id": lid,
			"exercise_id": lid,
			"level_index": i,
			"title": str(lvl.get("title", "Level %d" % (i + 1))),
			"unlocked": unlocked,
			"completed": completed,
			"mastered": stars >= 3,
			"current": is_current,
			"stars": stars,
			"best_points": int(p.get("best_points", 0)),
		})
	if not found_current and not states.is_empty():
		states[states.size() - 1]["current"] = true
	return states


static func playable_media_url(raw_url: String) -> String:
	var url := raw_url.strip_edges()
	if url.is_empty():
		return ""
	# Convert Google Drive /view link into direct /preview player link
	var idx := url.find("drive.google.com/file/d/")
	if idx >= 0:
		var rest := url.substr(idx + "drive.google.com/file/d/".length())
		var slash := rest.find("/")
		var fid := rest.substr(0, slash) if slash > 0 else rest
		return "https://drive.google.com/file/d/%s/preview" % fid
	return url


static func youtube_thumbnail_url(raw_url: String) -> String:
	var url := raw_url.strip_edges()
	var vid := ""
	for marker in ["watch?v=", "youtu.be/", "/embed/", "/shorts/"]:
		var pos := url.find(marker)
		if pos >= 0:
			var tail := url.substr(pos + marker.length())
			vid = tail.substr(0, 11)
			break
	if vid.length() == 11:
		return "https://img.youtube.com/vi/%s/hqdefault.jpg" % vid
	return ""


static func map_display_name(map_id: String) -> String:
	return str(MAP_NAMES.get(map_id, "Emerald Meadows"))


static func map_texture_path(map_id: String) -> String:
	return str(MAP_TEXTURES.get(map_id, "res://assets/level_map/background_levels.jpeg"))


static func format_lesson_size(raw: Dictionary) -> String:
	var bytes := JSON.stringify(raw).to_utf8_buffer().size()
	if bytes >= 1048576:
		return "%.1f MB" % (float(bytes) / 1048576.0)
	var kb := maxf(1.0, float(bytes) / 1024.0)
	return "%.0f KB" % kb


static func is_downloaded(lesson_id: String) -> bool:
	_ensure_dirs()
	return FileAccess.file_exists(LESSONS_DIR.path_join(_safe_filename(lesson_id) + ".json"))


static func delete_downloaded(lesson_id: String) -> void:
	_ensure_dirs()
	var path := LESSONS_DIR.path_join(_safe_filename(lesson_id) + ".json")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _safe_filename(id: String) -> String:
	var clean := ""
	for ch in id:
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			clean += ch
		else:
			clean += "_"
	return clean if not clean.is_empty() else "lesson"
