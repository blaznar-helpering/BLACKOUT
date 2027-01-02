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

func _wild(game: Node, name: String, x: float, z: float, yaw: float, pitch: float) -> void:
	await _shot(game, name, Vector3(x, game.wilds.height_at(x, z) + 0.2, z), yaw, pitch)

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
	await _shot(game, "05_corridor_end", Vector3(0, 0.1, -158), 0.0, 0.0)
	await _shot(game, "06_deep_room", Vector3(-6, 0.1, -121), PI * 0.5, -0.15)
	await _shot(game, "06b_deep_room", Vector3(6, 0.1, -157), -PI * 0.5, -0.15)
	await _shot(game, "06e_sector", Vector3(0, 0.1, -20), 0.0, 0.03)
	await _shot(game, "06f_wreck", Vector3(-1, 0.1, -43), 0.12, -0.08)
	await _shot(game, "06g_signs", Vector3(2.4, 0.1, -79), 0.55, 0.22)
	await _shot(game, "06h_specimens", Vector3(6, 0.1, -85), -PI * 0.5, 0.05)
	await _shot(game, "06i_darkroom", Vector3(-11.5, 0.1, -132), 0.0, 0.0)
	await _shot(game, "06c_exit_closed", Vector3(0, 0.1, -154), 0.0, 0.03)
	game.player.global_position = Vector3(0, 0.1, -159)
	await _wait(6.0)
	await _shot(game, "06d_exit_open", Vector3(0, 0.1, -157), 0.0, 0.03)
	game.player.global_position = Vector3(0, 0.1, -181)
	await _wait(3.0)
	game = await _ready_game()
	print("AFTER EXIT chapter=%s pos=%s floor=%s" % [saves.current_save["chapter"], game.player.global_position, game.player.is_on_floor()])
	await _wild(game, "07_forest", 0.0, 0.0, 0.0, 0.05)
	for id in ["hatchet", "pickaxe", "spear", "knife", "bandage", "cooked_fish", "scrap", "cloth", "hide", "stone"]:
		game.backpack.add(id, 2)
	game.backpack._wear("gauntlets")
	for entry in [["hatchet", "swing"], ["pickaxe", "mine"], ["spear", "jab"], ["knife", "slash"]]:
		game.backpack.assign(entry[0], 0)
		game.backpack.select(0)
		await _wait(1.0)
		await _shot(game, "hold_" + str(entry[0]), game.player.global_position, 0.0, -0.1)
	game._toggle_inventory()
	await _wait(1.0)
	root.get_texture().get_image().save_png("res://../shots/backpack.png")
	game.backpack.tab = 5
	game.backpack.focus = ""
	game.backpack.refresh()
	await _wait(1.0)
	root.get_texture().get_image().save_png("res://../shots/craft.png")
	game._toggle_inventory()
	game.backpack.assign("", 0)
	await _wild(game, "08_trail", 18.0, -100.0, 0.15, 0.1)
	await _wild(game, "09_river", -6.0, -255.0, 0.0, -0.15)
	await _wild(game, "10_lake", -160.0, -440.0, PI * 0.5, -0.1)
	await _wild(game, "11_ranger", 244.0, -150.0, -0.2, 0.15)
	await _wild(game, "12_truck", -256.0, -104.0, 0.75, -0.05)
	await _wild(game, "13_ruins", 235.0, -455.0, 0.0, 0.05)
	await _wild(game, "14_door", 0.0, -622.0, 0.0, 0.15)
	print("FPS %d draws %d tris %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	for chapter in [3, 4]:
		saves.current_save["chapter"] = chapter
		saves.save_game()
		reload_current_scene()
		await _wait(2.0)
		game = await _ready_game()
		if chapter == 3:
			await _shot(game, "15_tunnel", Vector3(0, 0.1, -8), 0.0, 0.0)
			var levels: Node = game.levels
			for entry in [["16_chamber", -136.0], ["17_arm", -248.0], ["18_upper", -330.0]]:
				var k: int = levels._nearest(entry[1])
				var at: Vector3 = levels.point(k)
				var ahead: Vector3 = levels.point(k + 3) - at
				await _shot(game, entry[0], at + Vector3(0, 0.2, 0), atan2(-ahead.x, -ahead.z), 0.1)
		else:
			var boss: Node3D = game.levels.boss
			await _shot(game, "19_dormant", Vector3(0, 0.1, 44), 0.0, 0.22)
			game.player.global_position = Vector3(0, 0.1, 30)
			await _wait(7.0)
			game.health = 100000.0
			await _shot(game, "20_awake", Vector3(0, 0.1, 6), 0.0, 0.42)
			boss.set_process(false)
			boss.position = Vector3(0, 0, -30)
			boss.rotation.y = 0.0
			await _shot(game, "21_front", Vector3(0, 0.1, 2), 0.0, 0.38)
			game.backpack.add("bow", 1)
			game.backpack.add("arrow", 30)
			game.backpack.assign("bow", 0)
			game.backpack.select(0)
			await _shot(game, "21b_bow", Vector3(0, 0.1, 4), 0.25, 0.4)
			await _shot(game, "22_close", Vector3(-7, 0.1, -17), -0.5, 0.75)
			await _shot(game, "23_side", Vector3(27, 0.1, -28), PI * 0.5, 0.38)
			await _shot(game, "24_back", Vector3(3, 0.1, -55), PI, 0.5)
			boss.set_process(true)
			game.health = 100000.0
			boss.attack = "slam"
			boss.attack_time = 0.0
			boss.attack_hand = 1
			boss.target = Vector3(5, 0, -16)
			game.player.global_position = Vector3(5, 0.1, -6)
			game.player.rotation.y = 0.0
			await _wait(2.0)
			await _shot(game, "25_hand_down", Vector3(5, 0.1, -9), 0.0, 0.1)
			game.backpack.add("pickaxe", 1)
			for i in range(2):
				boss._wound_red(i, 9, boss.global_position + Vector3(0, 16, 0))
			for i in range(2):
				boss.position = boss.drops[i]["under"]
				boss.detonate(boss.drops[i])
				await _wait(2.5)
			await _shot(game, "26_shattered", boss.position + Vector3(6, 0.1, 28), 0.2, 0.35)
			boss.hand_health = [0, 0]
			boss.phase = 3
			await _wait(3.0)
			await _shot(game, "27_crippled", boss.position + Vector3(0, 0.1, 27), 0.0, 0.25)
			boss.position = boss.drops[2]["under"]
			boss.detonate(boss.drops[2])
			await _wait(5.0)
			await _shot(game, "28_dead", boss.position + Vector3(0, 0.1, 27), 0.0, 0.15)
			await _shot(game, "29_spoils", boss.position + Vector3(0, 0.1, 30), 0.0, -0.05)
			var script: GDScript = load("res://scripts/items.gd")
			for id in script.DATA:
				if game.backpack.count(id) == 0:
					game.backpack.add(id, 1)
			for id in ["cyan_helmet", "cyan_plate", "cyan_gauntlets", "cyan_boots"]:
				game.backpack._wear(id)
			game.backpack.assign("cyan_blade", 0)
			game.backpack.select(0)
			game.attack()
			await _wait(0.25)
			root.get_texture().get_image().save_png("res://../shots/30_blast.png")
			for id in ["stone_axe", "hatchet", "stone_sword", "sword", "red_blade", "red_bow"]:
				game.backpack.assign(id, 0)
				game.backpack.select(0)
				await _wait(1.0)
				root.get_texture().get_image().save_png("res://../shots/held_%s.png" % id)
			game._toggle_inventory()
			for page in [["31a_tools", 1, "sword"], ["31b_armor", 2, "cyan_plate"], ["31c_food", 3, "cooked_fish"], ["31d_materials", 4, "orishanite"]]:
				game.backpack.tab = page[1]
				game.backpack.focus = page[2]
				game.backpack.refresh()
				await _wait(1.0)
				root.get_texture().get_image().save_png("res://../shots/%s.png" % page[0])
			game._toggle_inventory()
			change_scene_to_file("res://scenes/main_menu.tscn")
			await _wait(2.0)
			current_scene._start_new_game()
			await _wait(1.0)
			root.get_texture().get_image().save_png("res://../shots/32_modes.png")
	quit()
