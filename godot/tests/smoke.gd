extends SceneTree
# CI only: load a chapter on Ultra, open the new systems, and wait for the world to finish.

var frames := 0
var started := 0

func _process(_delta: float) -> bool:
	frames += 1
	var saves := root.get_node_or_null("SaveManager")
	if frames == 2:
		saves.set_setting("graphics_preset", "Ultra")
		saves.new_game()
		saves.current_save["chapter"] = int(OS.get_environment("BLACKOUT_CHAPTER"))
		saves.current_save["inventory"] = {"timber": 50}
		saves.save_game()
		change_scene_to_file("res://scenes/game.tscn")
		started = Time.get_ticks_msec()
	if frames > 2 and Time.get_ticks_msec() - started > 20000:
		var game := current_scene
		if game.player.is_physics_processing():
			if game.survival != null:
				game.survival.open_bag()
				for piece in ["Camp shelter", "Campfire", "Trap"]:
					game._place_structure(piece)
					game.player.position.z -= 6.0
				game.survival._light_torch()
				game.survival.give("fishing_rod", 1)
				game.survival.use_pond()
				game.survival.fish_timer = 0.0
				game.survival._process(0.1)
				game.survival.use_pond()
				print("FISH %d" % game.survival.count("raw_fish"))
			if _check(game):
				print("SMOKE OK")
		else:
			print("World did not finish loading")
		return true
	return false

func _hit(game: Node3D, from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [game.player.get_rid()]
	return not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _check(game: Node3D) -> bool:
	var good := true
	if game.survival != null:
		for i in range(57):
			var z := 5.0 - i * 5.0
			if not _hit(game, Vector3(1.0, 0.5, z), Vector3(1.0, -2.0, z)):
				print("NO FLOOR at z ", z)
				good = false
	else:
		for z in [29.0, 11.0, -9.0, -27.0, -45.0, -67.0, -85.0]:
			for side in [-1.0, 1.0]:
				var s := float(side)
				if _hit(game, Vector3(s * 3.0, 1.2, float(z)), Vector3(s * 6.0, 1.2, float(z))):
					print("BLOCKED doorway ", s, " ", z)
					good = false
				for x in [3.0, 4.25, 6.0, 12.0]:
					if not _hit(game, Vector3(s * float(x), 0.5, float(z)), Vector3(s * float(x), -2.0, float(z))):
						print("NO FLOOR at ", s * float(x), " ", z)
						good = false
	return good
