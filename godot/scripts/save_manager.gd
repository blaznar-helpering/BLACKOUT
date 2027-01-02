extends Node

const SAVE_PATH := "user://blackout_save.cfg"
const SETTINGS_PATH := "user://blackout_settings.cfg"
const SAVE_VERSION := 2

var current_save: Dictionary = {}
var deleted := false

func _default_save() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"chapter": 1,
		"chapter_name": "The Incident",
		"checkpoint": "recovery_bay",
		"position_x": 0.0,
		"position_y": 0.0,
		"position_z": 0.0,
		"world_flags": {},
		"inventory": {},
		"objectives": {},
		"play_time_seconds": 0.0,
		"last_saved_unix": 0
	}

func has_save() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	var version := int(config.get_value("save", "version", 0))
	return version >= 1 and version <= SAVE_VERSION

func new_game() -> void:
	deleted = false
	current_save = _default_save()
	save_game()

# Hardcore death: the file goes, and nothing may write it back.
func delete_save() -> void:
	current_save = {}
	deleted = true
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

func load_game() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return {}
	var version := int(config.get_value("save", "version", 0))
	if version < 1 or version > SAVE_VERSION:
		return {}
	current_save = _default_save()
	for key in current_save.keys():
		current_save[key] = config.get_value("save", key, current_save[key])
	current_save["version"] = SAVE_VERSION
	return current_save.duplicate(true)

func save_game() -> void:
	if current_save.is_empty() or deleted:
		return
	current_save["version"] = SAVE_VERSION
	current_save["last_saved_unix"] = int(Time.get_unix_time_from_system())
	var config := ConfigFile.new()
	for key in current_save:
		config.set_value("save", key, current_save[key])
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("BLACKOUT save failed: %s" % error_string(error))

func save_player_position(position: Vector3) -> void:
	if deleted:
		return
	if current_save.is_empty():
		load_game()
	if current_save.is_empty():
		new_game()
	current_save["position_x"] = position.x
	current_save["position_y"] = position.y
	current_save["position_z"] = position.z
	save_game()

func set_checkpoint(chapter: int, chapter_name: String, checkpoint_name: String, position: Vector3) -> void:
	if deleted:
		return
	if current_save.is_empty():
		load_game()
	if current_save.is_empty():
		new_game()
	current_save["chapter"] = chapter
	current_save["chapter_name"] = chapter_name
	current_save["checkpoint"] = checkpoint_name
	current_save["position_x"] = position.x
	current_save["position_y"] = position.y
	current_save["position_z"] = position.z
	save_game()

func set_world_flag(flag_name: String, value: Variant = true) -> void:
	if deleted:
		return
	if current_save.is_empty():
		load_game()
	if current_save.is_empty():
		new_game()
	var flags: Dictionary = current_save.get("world_flags", {})
	flags[flag_name] = value
	current_save["world_flags"] = flags
	save_game()

func set_inventory_item(item_id: String, quantity: int) -> void:
	if deleted:
		return
	if current_save.is_empty():
		load_game()
	if current_save.is_empty():
		new_game()
	var inventory: Dictionary = current_save.get("inventory", {})
	if quantity <= 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = quantity
	current_save["inventory"] = inventory
	save_game()

func set_objective_state(objective_id: String, completed: bool) -> void:
	if deleted:
		return
	if current_save.is_empty():
		load_game()
	if current_save.is_empty():
		new_game()
	var objectives: Dictionary = current_save.get("objectives", {})
	objectives[objective_id] = completed
	current_save["objectives"] = objectives
	save_game()

func add_play_time(seconds: float) -> void:
	if deleted:
		return
	if current_save.is_empty():
		load_game()
	if current_save.is_empty():
		new_game()
	current_save["play_time_seconds"] = float(current_save.get("play_time_seconds", 0.0)) + maxf(seconds, 0.0)

func get_setting(key: String, fallback: Variant) -> Variant:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return fallback
	return config.get_value("settings", key, fallback)

func set_setting(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("settings", key, value)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("BLACKOUT settings save failed: %s" % error_string(error))

func get_graphics_preset() -> String:
	return str(get_setting("graphics_preset", "Balanced"))

func apply_frame_limit() -> void:
	match get_graphics_preset():
		"Battery Saver":
			Engine.max_fps = 30
		"Ultra", "High":
			Engine.max_fps = 60
		_:
			Engine.max_fps = 45
