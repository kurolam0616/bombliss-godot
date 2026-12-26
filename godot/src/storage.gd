class_name BlStorage
extends RefCounted
## Persistent settings & custom config under user://settings.json (or --userdir= override for tests).

var base_dir: String = "user://"


func _init(p_base_dir: String = "") -> void:
	if not p_base_dir.is_empty():
		base_dir = p_base_dir
		if not base_dir.ends_with("/"):
			base_dir += "/"
		DirAccess.make_dir_recursive_absolute(base_dir)
	else:
		base_dir = "user://"


func settings_path() -> String:
	return base_dir + "settings.json"


func custom_path() -> String:
	return base_dir + "custom.json"


static func default_settings() -> Dictionary:
	return {
		"bestScores": {
			BlConst.DIFF_CASUAL: 0,
			BlConst.DIFF_NORMAL: 0,
			BlConst.DIFF_EXPERT: 0,
			BlConst.DIFF_CUSTOM: 0,
		},
		"muted": false,
		"bgm": true,
		"lang": "",
		"perf": "",
	}


func load_settings() -> Dictionary:
	var out: Dictionary = default_settings()
	var path: String = settings_path()
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var raw: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	if parsed.has("bestScores") and typeof(parsed["bestScores"]) == TYPE_DICTIONARY:
		var bs: Dictionary = parsed["bestScores"]
		for d in BlConst.ALL_DIFFICULTIES:
			out["bestScores"][d] = maxi(0, int(bs.get(d, 0)))
	out["muted"] = bool(parsed.get("muted", false))
	out["bgm"] = bool(parsed.get("bgm", true))
	var lang_str: String = BlI18n.normalize_lang(str(parsed.get("lang", "")))
	out["lang"] = lang_str
	var perf_str: String = str(parsed.get("perf", ""))
	out["perf"] = perf_str if (perf_str == "low" or perf_str == "high") else ""
	return out


func save_settings(settings: Dictionary) -> bool:
	var path: String = settings_path()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(settings, "  "))
	f.close()
	return true


static func best_score(settings: Dictionary, diff: String) -> int:
	if settings.has("bestScores") and typeof(settings["bestScores"]) == TYPE_DICTIONARY:
		return maxi(0, int(settings["bestScores"].get(diff, 0)))
	return 0


func record_best(settings: Dictionary, diff: String, score: int) -> bool:
	if score > best_score(settings, diff):
		settings["bestScores"][diff] = score
		save_settings(settings)
		return true
	return false


func load_custom() -> BlPieces.CustomConfig:
	BlPieces.ensure_init()
	var path: String = custom_path()
	if not FileAccess.file_exists(path):
		return BlPieces.default_custom_config()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return BlPieces.default_custom_config()
	var raw: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return BlPieces.default_custom_config()
	var sel: Array = []
	if parsed.has("selectedPieces") and typeof(parsed["selectedPieces"]) == TYPE_ARRAY:
		for n in parsed["selectedPieces"]:
			var ns: String = str(n)
			if BlPieces.ALL_PIECES.has(ns):
				sel.append(ns)
	else:
		return BlPieces.default_custom_config()
	var bp: int = clampi(int(parsed.get("bombsPerPiece", 1)), 0, 2)
	var iv: int = int(parsed.get("bombPieceInterval", BlConst.ALL_BOMB_INTERVAL))
	if not BlConst.CUSTOM_BOMB_INTERVAL_OPTIONS.has(iv):
		iv = BlConst.ALL_BOMB_INTERVAL
	return BlPieces.CustomConfig.new(sel, bp, iv)


func save_custom(cfg: BlPieces.CustomConfig) -> bool:
	var path: String = custom_path()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(cfg.to_dict(), "  "))
	f.close()
	return true
