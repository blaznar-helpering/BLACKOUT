extends Node

const SAVE_PATH := "user://blackout_save.cfg"
const SETTINGS_PATH := "user://blackout_settings.cfg"
const SAVE_VERSION := 1

var current_save: Dictionary = {}

func has_save() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	return int(config.get_value("save", "version", 0)) == SAVE_VERSION

func new_game() -> void:
	current_save = {
		"version": SAVE_VERSION,
		"chapter": 1,
		"chapter_name": "The Incident",
		"checkpoint": "recovery_bay",
		"position_x": 0.0,
		"position_y": 0.0,
		"position_z": 0.0
	}
	save_game()

func load_game() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return {}
	if int(config.get_value("save", "version", 0)) != SAVE_VERSION:
		return {}
	current_save = {
		"version": SAVE_VERSION,
		"chapter": int(config.get_value("save", "chapter", 1)),
		"chapter_name": str(config.get_value("save", "chapter_name", "The Incident")),
		"checkpoint": str(config.get_value("save", "checkpoint", "recovery_bay")),
		"position_x": float(config.get_value("save", "position_x", 0.0)),
		"position_y": float(config.get_value("save", "position_y", 0.0)),
		"position_z": float(config.get_value("save", "position_z", 0.0))
	}
	return current_save.duplicate(true)

func save_game() -> void:
	var config := ConfigFile.new()
	for key in current_save:
		config.set_value("save", key, current_save[key])
	config.save(SAVE_PATH)

func save_player_position(position: Vector3) -> void:
	if current_save.is_empty():
		current_save = load_game()
	if current_save.is_empty():
		new_game()
	current_save["position_x"] = position.x
	current_save["position_y"] = position.y
	current_save["position_z"] = position.z
	save_game()

func get_setting(key: String, fallback: Variant) -> Variant:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return fallback
	return config.get_value("settings", key, fallback)

func set_setting(key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("settings", key, value)
	config.save(SETTINGS_PATH)

func get_graphics_preset() -> String:
	return str(get_setting("graphics_preset", "Balanced"))

func apply_frame_limit() -> void:
	var preset := get_graphics_preset()
	match preset:
		"Battery Saver":
			Engine.max_fps = 30
		"High":
			Engine.max_fps = 60
		_:
			Engine.max_fps = 45
