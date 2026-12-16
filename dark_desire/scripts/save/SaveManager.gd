extends Node

const SAVE_DIR := "user://saves/"
const SLOTS := ["autosave", "slot_1", "slot_2", "slot_3"]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func get_slot_path(slot_name: String) -> String:
	return SAVE_DIR + slot_name + ".json"


func has_save(slot_name: String) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_name))


func has_any_save() -> bool:
	for s in SLOTS:
		if has_save(s):
			return true
	return false


func get_latest_slot() -> String:
	var best_slot := ""
	var best_time := -1
	for s in SLOTS:
		var path := get_slot_path(s)
		if FileAccess.file_exists(path):
			var t := FileAccess.get_modified_time(path)
			if int(t) > best_time:
				best_time = int(t)
				best_slot = s
	return best_slot


func save_game(slot_name: String = "slot_1") -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var data := GameState.serialize_state()
	data["saved_at"] = Time.get_datetime_string_from_system()
	var json_str := JSON.stringify(data, "\t")
	var f := FileAccess.open(get_slot_path(slot_name), FileAccess.WRITE)
	if f == null:
		GameEvents.save_completed.emit(slot_name, false)
		return false
	f.store_string(json_str)
	f.close()
	GameEvents.save_completed.emit(slot_name, true)
	GameEvents.notification_pushed.emit(
		LocalizationManager.t("SAVE_GAME"),
		LocalizationManager.t("SAVED_MSG"),
		Color(0.4, 0.9, 1.0)
	)
	return true


func load_game(slot_name: String = "slot_1") -> bool:
	var path := get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		GameEvents.load_completed.emit(slot_name, false)
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		GameEvents.load_completed.emit(slot_name, false)
		return false
	var json := JSON.new()
	var err := json.parse(f.get_as_text())
	f.close()
	if err != OK or typeof(json.data) != TYPE_DICTIONARY:
		GameEvents.load_completed.emit(slot_name, false)
		return false
	var ok := GameState.deserialize_state(json.data)
	GameEvents.load_completed.emit(slot_name, ok)
	if ok:
		GameEvents.notification_pushed.emit(
			LocalizationManager.t("LOAD_GAME"),
			LocalizationManager.t("LOADED_MSG"),
			Color(0.4, 0.9, 1.0)
		)
	return ok


func get_slot_summary(slot_name: String) -> Dictionary:
	var path := get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var json := JSON.new()
	var err := json.parse(f.get_as_text())
	f.close()
	if err != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	var parsed: Dictionary = json.data
	var cid := String(parsed.get("active_character_id", "kaelen"))
	var roster: Dictionary = parsed.get("roster", {})
	var cstate: Dictionary = roster.get(cid, {})
	return {
		"slot": slot_name,
		"char_id": cid,
		"level": int(cstate.get("level", 1)),
		"area_id": String(parsed.get("current_area_id", "hub")),
		"saved_at": String(parsed.get("saved_at", "")),
	}
