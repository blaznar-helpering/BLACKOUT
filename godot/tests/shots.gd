extends SceneTree
# CI only: play from Chapter 1 into Chapter 2 and save screenshots.

var started := false

func _process(_delta: float) -> bool:
	if not started:
		started = true
		_run()
	return false

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _ready_game() -> Node:
	for i in range(120):
		await _wait(1.0)
		if current_scene != null and current_scene.get("player") != null and current_scene.player.is_physics_processing():
			break
	await _wait(2.0)
	return current_scene

func _shot(game: Node, name: String, pos: Vector3, yaw: float, pitch: float) -> void:
	game.player.global_position = pos
	game.player.velocity = Vector3.ZERO
	game.player.rotation.y = yaw
	game.player.camera.rotation.x = pitch
	await _wait(2.5)
	print("SHOT %s y=%.2f floor=%s" % [name, game.player.global_position.y, game.player.is_on_floor()])
	root.get_texture().get_image().save_png("res://../shots/%s.png" % name)

func _run() -> void:
	await _wait(0.5)
	var saves := root.get_node("SaveManager")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _wait(3.0)
	root.get_texture().get_image().save_png("res://../shots/00_menu.png")
	saves.set_setting("graphics_preset", "Ultra")
	saves.new_game()
	saves.current_save["inventory"] = {"security_keycard": 1, "timber": 40}
	saves.save_game()
	change_scene_to_file("res://scenes/game.tscn")
	var game: Node = await _ready_game()
	await _shot(game, "01_spawn", Vector3(0, 0.1, 0), 0.0, 0.0)
	await _shot(game, "02_body", Vector3(0, 0.1, -2), 0.0, -1.1)
	await _shot(game, "03_room_west", Vector3(-6, 0.1, -9), PI * 0.5, -0.15)
	await _shot(game, "04_room_doorway", Vector3(-6, 0.1, -27), -PI * 0.5, -0.5)
	await _shot(game, "05_corridor_end", Vector3(0, 0.1, -86), 0.0, 0.0)
	await _shot(game, "06_rear", Vector3(0, 0.1, 20), PI, 0.0)
	game.player.global_position = Vector3(0, 0.1, -93)
	await _wait(3.0)
	game = await _ready_game()
	print("AFTER EXIT chapter=%s pos=%s floor=%s" % [saves.current_save["chapter"], game.player.global_position, game.player.is_on_floor()])
	await _shot(game, "07_forest", game.player.global_position, 0.0, 0.0)
	await _shot(game, "08_forest_body", Vector3(0, 0.1, -10), 0.0, -1.1)
	await _shot(game, "10_tree", Vector3(0, 0.1, -20), PI * 0.5, 0.35)
	await _shot(game, "11_bush_pond", Vector3(0, 0.1, -9), -PI * 0.35, -0.25)
	await _shot(game, "09_hill_door", Vector3(0, 0.1, -272), 0.0, 0.0)
	quit()
