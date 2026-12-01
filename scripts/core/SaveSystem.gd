extends Node
## Persistent JSON Save & Load system for Runway City.

const SAVE_DIR: String = "user://saves/"
const SAVE_VERSION: String = "1.0.0"


func ensure_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func get_slot_path(slot_name: String = "slot_1") -> String:
	var clean: String = slot_name.strip_edges().replace("/", "_").replace("\\", "_")
	if clean.is_empty():
		clean = "slot_1"
	return SAVE_DIR + clean + ".json"


func save_game(slot_name: String = "slot_1") -> Dictionary:
	ensure_save_dir()
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game_state": GameState.serialize(),
		"economy": Economy.serialize(),
		"business_engine": BusinessEngine.serialize(),
		"reasoning_engine": BusinessReasoningEngine.serialize(),
	}
	var path: String = get_slot_path(slot_name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "Unable to write save file: " + path}
	file.store_string(JSON.stringify(payload, "  "))
	file.close()
	EventBus.toast_requested.emit("Game Saved", "Saved progress to %s." % slot_name, "info")
	return {"ok": true, "path": path}


func load_game(slot_name: String = "slot_1") -> Dictionary:
	var path: String = get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Save slot not found: " + slot_name}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "Unable to read save file."}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "error": "Corrupted save format."}

	var payload: Dictionary = parsed
	if payload.has("game_state"):
		GameState.deserialize(payload["game_state"])
	if payload.has("economy"):
		Economy.deserialize(payload["economy"])
	if payload.has("business_engine"):
		BusinessEngine.deserialize(payload["business_engine"])
	if payload.has("reasoning_engine"):
		BusinessReasoningEngine.deserialize(payload["reasoning_engine"])

	EventBus.save_loaded.emit()
	EventBus.settings_changed.emit()
	return {"ok": true}


func has_save(slot_name: String = "slot_1") -> bool:
	return FileAccess.file_exists(get_slot_path(slot_name))


func get_save_summary(slot_name: String = "slot_1") -> Dictionary:
	var path: String = get_slot_path(slot_name)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var gs: Dictionary = parsed.get("game_state", {})
	return {
		"slot": slot_name,
		"player_name": gs.get("player_name", "Founder"),
		"day": int(gs.get("day", 1)),
		"chapter": int(gs.get("current_chapter", 1)),
		"cash": float(gs.get("personal_cash", 0.0)),
	}
