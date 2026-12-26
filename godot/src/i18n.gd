class_name BlI18n
extends RefCounted
## 4-language i18n loader from res://assets/strings.json (111 keys x 4 langs verbatim).

const SUPPORTED_LANGS: Array[String] = ["zh-Hant", "zh-Hans", "en", "ja"]
const STRINGS_PATH := "res://assets/strings.json"

var tables: Dictionary = {}
var current_lang: String = "zh-Hant"


func _init() -> void:
	_load_strings()


func _load_strings() -> void:
	var f := FileAccess.open(STRINGS_PATH, FileAccess.READ)
	if f == null:
		push_error("BlI18n: failed to open " + STRINGS_PATH)
		return
	var text: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		tables = parsed
	else:
		push_error("BlI18n: invalid JSON in " + STRINGS_PATH)


static func normalize_lang(raw: String) -> String:
	var s: String = raw.strip_edges().to_lower().replace("_", "-")
	if s.is_empty():
		return ""
	if s == "zh-hant" or s.begins_with("zh-tw") or s.begins_with("zh-hk") or s.begins_with("zh-mo") or s == "tc":
		return "zh-Hant"
	if s == "zh-hans" or s.begins_with("zh-cn") or s.begins_with("zh-sg") or s == "sc" or s == "zh":
		return "zh-Hans"
	if s.begins_with("ja") or s == "jp":
		return "ja"
	if s.begins_with("en"):
		return "en"
	return ""


static func detect_os_lang() -> String:
	var loc: String = OS.get_locale()
	var norm: String = normalize_lang(loc)
	return norm if not norm.is_empty() else "zh-Hant"


func set_lang(code: String) -> String:
	var norm: String = normalize_lang(code)
	if norm.is_empty() or not tables.has(norm):
		return current_lang
	current_lang = norm
	return current_lang


func cycle_lang() -> String:
	var idx: int = SUPPORTED_LANGS.find(current_lang)
	if idx < 0:
		idx = 0
	current_lang = SUPPORTED_LANGS[(idx + 1) % SUPPORTED_LANGS.size()]
	return current_lang


func t(key: String, params: Dictionary = {}) -> String:
	var tbl: Dictionary = tables.get(current_lang, {})
	var s: String = ""
	if tbl.has(key):
		s = str(tbl[key])
	elif tables.has("en") and tables["en"].has(key):
		s = str(tables["en"][key])
	else:
		s = key
	if not params.is_empty():
		for k in params.keys():
			s = s.replace("{" + str(k) + "}", str(params[k]))
	return s


func t_plain(key: String, params: Dictionary = {}) -> String:
	return t(key, params).replace("<strong>", "").replace("</strong>", "")


func t_bbcode(key: String, params: Dictionary = {}) -> String:
	return t(key, params).replace("<strong>", "[b][color=#ffd700]").replace("</strong>", "[/color][/b]")


func diff_label(diff: String) -> String:
	return t("diff." + (diff if not diff.is_empty() else BlConst.DIFF_NORMAL))


func localize_blast_type(bt: String) -> String:
	if bt == "Cross":
		return t("blast.cross")
	if bt == "Cross+":
		return t("blast.crossPlus")
	return bt


func get_table(lang_code: String = "") -> Dictionary:
	var c: String = normalize_lang(lang_code) if not lang_code.is_empty() else current_lang
	if tables.has(c):
		return tables[c].duplicate()
	return {}
