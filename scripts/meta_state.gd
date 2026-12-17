extends RefCounted
## Persistent settings, chapter ledger and in-progress reading snapshot.

const Data = preload("res://scripts/folio_data.gd")

const DEFAULT_SAVE_PATH := "user://unreadable_save.json"
const SAVE_VERSION := 1
const DEFAULT_SETTINGS := {
	"reduce_motion": false,
	"high_contrast": false,
	"large_text": false,
	"sound_on": true,
}

var save_path := DEFAULT_SAVE_PATH
var settings: Dictionary = {}
var seen_howto := false
var chapters_completed: Array = []
var chapter_keys: Dictionary = {}
var reading: Dictionary = {}
var total_lifts := 0
var total_wrong := 0


func _init(path: String = "") -> void:
	save_path = path if path != "" else DEFAULT_SAVE_PATH
	reset_defaults()


func reset_defaults() -> void:
	settings = DEFAULT_SETTINGS.duplicate(true)
	seen_howto = false
	chapters_completed = []
	chapter_keys = {}
	reading = {}
	total_lifts = 0
	total_wrong = 0


func get_setting(key: String) -> bool:
	return bool(settings.get(key, DEFAULT_SETTINGS.get(key, false)))


func set_setting(key: String, value: bool) -> void:
	if DEFAULT_SETTINGS.has(key):
		settings[key] = bool(value)


func toggle_setting(key: String) -> bool:
	if not DEFAULT_SETTINGS.has(key):
		return false
	var next := not get_setting(key)
	settings[key] = next
	return next


func has_reading() -> bool:
	return not reading.is_empty()


func store_reading(value) -> void:
	if value is Dictionary:
		reading = (value as Dictionary).duplicate(true)
	elif value != null and value.has_method("serialize"):
		reading = value.serialize()
	if reading.is_empty():
		return
	if bool(reading.get("chapter_complete", false)):
		var key := str(reading.get("chapter_key", ""))
		if key == "":
			key = str(Data.chapter().get("key_word", ""))
		mark_chapter_done(str(Data.chapter().get("id", "ch1")), key)


func mark_chapter_done(id: String, key: String) -> void:
	if not chapters_completed.has(id):
		chapters_completed.append(id)
	if key != "":
		chapter_keys[id] = key


func chapter_done(id: String) -> bool:
	return chapters_completed.has(id)


func chapter_key(id: String) -> String:
	return str(chapter_keys.get(id, ""))


func save() -> bool:
	var payload := {
		"version": SAVE_VERSION,
		"settings": settings.duplicate(true),
		"seen_howto": seen_howto,
		"chapters_completed": chapters_completed.duplicate(),
		"chapter_keys": chapter_keys.duplicate(true),
		"reading": reading.duplicate(true),
		"total_lifts": total_lifts,
		"total_wrong": total_wrong,
	}
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.close()
	return true


func load_save() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var raw := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed
	settings = DEFAULT_SETTINGS.duplicate(true)
	var raw_settings = d.get("settings", {})
	if raw_settings is Dictionary:
		for key in DEFAULT_SETTINGS.keys():
			if raw_settings.has(key) and raw_settings[key] is bool:
				settings[key] = bool(raw_settings[key])
	seen_howto = bool(d.get("seen_howto", false)) if d.get("seen_howto", false) is bool else false
	chapters_completed = []
	var raw_done = d.get("chapters_completed", [])
	if raw_done is Array:
		for id in raw_done:
			if id is String and id != "" and not chapters_completed.has(id):
				chapters_completed.append(id)
	chapter_keys = {}
	var raw_keys = d.get("chapter_keys", {})
	if raw_keys is Dictionary:
		for id in raw_keys.keys():
			if id is String and raw_keys[id] is String:
				chapter_keys[id] = raw_keys[id]
	reading = {}
	var raw_reading = d.get("reading", {})
	if raw_reading is Dictionary:
		reading = (raw_reading as Dictionary).duplicate(true)
	total_lifts = maxi(0, _to_int(d.get("total_lifts", 0)))
	total_wrong = maxi(0, _to_int(d.get("total_wrong", 0)))
	return true


func _to_int(v) -> int:
	if v is int or v is float:
		return int(v)
	if v is String and v.is_valid_int():
		return int(v)
	return 0