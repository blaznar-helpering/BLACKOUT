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

# Stand in front of a real forest tree and press USE, bare handed and with the hatchet.
func _punch(game: Node3D) -> bool:
	var trunks: Array = get_nodes_in_group("tree")
	if trunks.is_empty():
		print("NO TREES")
		return false
	var saves := root.get_node("SaveManager")
	game.backpack.slots[game.backpack.selected] = ""
	var tried := 0
	for body in trunks:
		for shape in body.get_children():
			var at: Vector3 = shape.global_position
			game.player.global_position = Vector3(at.x, game.wilds.height_at(at.x, at.z + 1.8) + 0.05, at.z + 1.8)
			game.player.rotation.y = 0.0
			game.player.camera.rotation.x = 0.0
			game.player.force_update_transform()
			var before := int(saves.current_save.get("inventory", {}).get("timber", 0))
			var health: float = game.health
			game._use_focused_object()
			var gained := int(saves.current_save.get("inventory", {}).get("timber", 0)) - before
			if gained == 1:
				var lost: float = health - game.health
				game.backpack.add("hatchet", 1)
				game.backpack.assign("hatchet", game.backpack.selected)
				health = game.health
				before += 1
				game._use_focused_object()
				var chopped := int(saves.current_save.get("inventory", {}).get("timber", 0)) - before
				print("PUNCH timber=1 lost=%.2f | AXE timber=%d lost=%.2f" % [lost, chopped, health - game.health])
				return is_equal_approx(lost, 0.2) and chopped == 3 and is_equal_approx(health, game.health)
			tried += 1
			if tried > 30:
				print("PUNCH FAILED")
				return false
	return false

func _check(game: Node3D) -> bool:
	var good := true
	if game.wilds != null:
		for i in range(18):
			for j in range(16):
				var x := -374.0 + i * 44.0
				var z := 10.0 - j * 41.0
				var h: float = game.wilds.height_at(x, z)
				if not _hit(game, Vector3(x, h + 0.3, z), Vector3(x, h - 0.6, z)):
					print("NO FLOOR at ", x, " ", z)
					good = false
		print("CORES ", game.wilds.cores.size(), " | ", game.wilds.objective_text())
		good = good and game.wilds.cores.size() == 3
		good = _punch(game) and good
	elif game.levels != null and game.levels.chapter == 3:
		for i in range(2, game.levels.samples.size() - 2, 2):
			var p: Vector3 = game.levels.point(i)
			if not _hit(game, p + Vector3(0, 1.5, 0), p + Vector3(0, -1.5, 0)):
				print("NO FLOOR at ", p)
				good = false
	elif game.levels != null:
		var boss: Node3D = game.levels.boss
		game.backpack.add("pickaxe", 1)
		game.backpack.assign("pickaxe", 0)
		game.backpack.select(0)
		# Run every attack once, then play the fight through.
		boss._wake_now()
		for kind in ["slam", "shock", "swipe", "throw"]:
			boss.attack = kind
			boss.attack_time = 0.0
			boss.target = Vector3(4, 0, -12)
			for i in range(70):
				boss._run_attack(0.1) if boss.attack != "" else null
				boss._process(0.02)
		game.health = 100.0
		boss.position = boss.drops[0]["under"]
		good = not boss.detonate(boss.drops[0]) and good # healed, charge kept
		# Break the orishanite with real arrows, aimed from close by.
		game.backpack.add("bow", 1)
		game.backpack.add("arrow", 60)
		boss.set_process(false)
		for i in range(2):
			for shot in range(6):
				if boss.red_health[i] <= 0:
					break
				var aim: Vector3 = boss.body.global_transform * (boss.arms[i]["elbow"] as Vector3).lerp(boss.arms[i]["end"], 0.5)
				good = boss.projectile_hit(aim + Vector3(0, 0, 8), aim - Vector3(0, 0, 2), 1) and good
		boss.set_process(true)
		print("RED LEFT ", boss.red_left())
		good = good and boss.red_left() == 0
		var arrows: int = game.backpack.count("arrow")
		game.backpack.assign("bow", 0)
		game.backpack.select(0)
		game.next_shot = 0.0
		game.player.camera.rotation.x = 1.2
		game.attack()
		print("ARROWS USED ", arrows - game.backpack.count("arrow"))
		good = good and arrows - game.backpack.count("arrow") == 1
		game.backpack.add("cyanite", 20)
		game.backpack.add("orishanite", 20)
		game.backpack.add("scrap", 20)
		game.backpack.add("timber", 20)
		game.backpack.add("hide", 2)
		# Craft every recipe once, render every icon, hold every tool and wear every piece.
		var script: GDScript = load("res://scripts/items.gd")
		for id in ["longbow", "cyan_bow"]:
			game.backpack._craft(id)
			good = game.backpack.count(id) == 1 and good
		var made := 0
		for id in script.RECIPES:
			for part in script.RECIPES[id]:
				game.backpack.add(part, script.RECIPES[id][part])
			if game.backpack.count(id) == 0 or script.category(id) in ["material", "food"]:
				var before: int = game.backpack.count(id)
				game.backpack._craft(id)
				made += int(game.backpack.count(id) > before)
		for id in script.DATA:
			good = script.picture(id) != null and good
			if script.category(id) == "tool":
				game.body_model.hold(id)
				game.attack_wait = 0.0
				game.body_model.attack(id)
		print("CRAFTED ", made, " PICTURES ", script.pictures.size(), "/", script.DATA.size())
		for prefix in ["cyan", "red"]:
			for id in script.ARMOR:
				if id.begins_with(prefix + "_") and not game.backpack.worn().has(id):
					game.backpack._wear(id)
			print("SET ", prefix, " ", game.backpack.full_set(prefix), " armor=%.2f" % game.backpack.armor())
			good = game.backpack.full_set(prefix) and good
		game.health = 5.0
		game._damage(90.0, "test")
		print("REVIVED ", game.health)
		good = good and game.health == 50.0
		for id in ["cyan_blade", "red_blade"]:
			game.backpack.assign(id, 0)
			game.backpack.select(0)
			game.ability_wait = 0.0
			game.use_ability()
			game._land_attack(id)
		print("ABILITIES surge=", game.power() == 2)
		game.backpack.assign("pickaxe", 0)
		game.health = 100.0
		for i in range(2):
			boss.position = boss.drops[i]["under"]
			good = boss.detonate(boss.drops[i]) and good
		print("PHASE ", boss.phase)
		for i in range(2):
			for hit in range(3):
				boss.state = "fight"
				boss.planted[i] = 2.0
				good = boss.strike(i) and good
		print("PHASE ", boss.phase)
		boss.position = boss.drops[2]["under"]
		good = boss.detonate(boss.drops[2]) and good
		var ore := 0
		for node in get_nodes_in_group("action"):
			if node.get_parent() == game.levels:
				ore += 1
		print("ACTIONS ", ore)
		game.backpack.select(0)
		for mode in ["easy", "hardcore"]:
			root.get_node("SaveManager").set_world_flag("difficulty", mode)
			game.health = 100.0
			game.backpack.flags()["worn"] = []
			game.surge_time = 0.0
			game._damage(10.0, "test")
			print("MODE ", mode, " damage ", 100.0 - game.health)
		print("BOSS ", boss.state, " health bar ", boss.bar.value)
		good = good and boss.state == "dead"
	else:
		for z in [29.0, 11.0, -9.0, -27.0, -45.0, -67.0, -85.0, -103.0, -121.0, -139.0, -157.0]:
			for side in [-1.0, 1.0]:
				var s := float(side)
				if _hit(game, Vector3(s * 3.0, 2.6, float(z)), Vector3(s * 5.0, 2.6, float(z))):
					print("BLOCKED doorway ", s, " ", z)
					good = false
				for x in [3.0, 4.25, 6.0, 16.0]:
					if not _hit(game, Vector3(s * float(x), 0.5, float(z)), Vector3(s * float(x), -2.0, float(z))):
						print("NO FLOOR at ", s * float(x), " ", z)
						good = false
	return good
