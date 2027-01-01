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
			print("SMOKE OK")
		else:
			print("World did not finish loading")
		return true
	return false
