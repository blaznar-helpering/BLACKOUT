extends Node3D
# Chapter 2 survival: fishing, cooking, traps, torch, sleeping, day/night and cold.

const DAY_SECONDS := 240.0
const NIGHT_SECONDS := 180.0
const NAMES := {"raw_fish": "Raw fish", "cooked_fish": "Cooked fish", "raw_meat": "Raw meat", "cooked_meat": "Cooked meat", "boiled_water": "Boiled water"}

var game: Node3D
var clock := 0.0
var cold_tick := 0.0
var fires: Array[Node3D] = []
var shelters: Array[Node3D] = []
var layer: CanvasLayer
var panel: PanelContainer
var info: Label
var fishing := 0 # 0 idle, 1 waiting, 2 biting
var fish_timer := 0.0
var torch: OmniLight3D
var torch_left := 0.0

func setup(owner_game: Node3D) -> void:
	game = owner_game
	clock = float(SaveManager.current_save.get("world_flags", {}).get("clock", 0.0))
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	info = Label.new()
	info.position = Vector2(420, 18)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(info)
	var bag := Button.new()
	bag.text = "BAG"
	bag.anchor_left = 1.0
	bag.anchor_right = 1.0
	bag.offset_left = -150
	bag.offset_right = -18
	bag.offset_top = 186
	bag.offset_bottom = 230
	bag.add_to_group("touch_ui")
	bag.pressed.connect(open_bag)
	layer.add_child(bag)
	# The pond sits beside the trail near the start.
	var pond: StaticBody3D = game._make_resource("pond", "POND - DRINK OR FISH", Vector3(-5.0, 0.05, -28.0), Vector3(3.6, 0.3, 3.6), Color(0.05, 0.16, 0.24), 999, 1.0)
	pond.add_to_group("pond")

func count(item: String) -> int:
	return int(SaveManager.current_save.get("inventory", {}).get(item, 0))

func give(item: String, amount: int) -> void:
	SaveManager.set_inventory_item(item, count(item) + amount)
	game._refresh_inventory_panel()

func is_night() -> bool:
	return fmod(clock, DAY_SECONDS + NIGHT_SECONDS) >= DAY_SECONDS

func _near(list: Array[Node3D], distance: float) -> bool:
	for node in list:
		if is_instance_valid(node) and node.global_position.distance_to(game.player.global_position) < distance:
			return true
	return false

func _process(delta: float) -> void:
	if game == null or game.paused or game.survival_dead:
		return
	clock += delta
	var warm := _near(fires, 6.0) or _near(shelters, 2.0)
	if is_night() and not warm:
		cold_tick += delta
		if cold_tick >= 3.0:
			cold_tick = 0.0
			game._damage(2.0, "Froze in the night")
	else:
		cold_tick = 0.0
	var sky_env: Environment = game.night_environment
	if sky_env != null:
		var sky_material: ShaderMaterial = game.sky_material
		var target := 1.0 if is_night() else 0.0
		var current: float = float(sky_material.get_meta("night", 0.0))
		# Step the sky rarely so its lighting is not rebuilt every frame.
		if absf(target - current) > 0.01:
			current = move_toward(current, target, delta * 0.2)
			sky_material.set_meta("night", current)
			sky_material.set_shader_parameter("night", snappedf(current, 0.1))
		sky_env.ambient_light_energy = lerpf(sky_env.ambient_light_energy, 0.55 if is_night() else 1.5, delta * 0.5)
	info.text = ("NIGHT - %s" % ("WARM" if warm else "FREEZING! FIND FIRE OR SHELTER")) if is_night() else "DAY"
	if fishing > 0:
		fish_timer -= delta
		info.text += "\nBITE! PRESS USE NOW!" if fishing == 2 else "\nFishing... wait for a bite"
		if fish_timer <= 0.0:
			if fishing == 1:
				fishing = 2
				fish_timer = 1.5
				Input.vibrate_handheld(200)
			else:
				fishing = 0
				game._set_status_message("IT GOT AWAY")
	if torch_left > 0.0:
		torch_left -= delta
		torch.global_position = game.player.global_position + Vector3(0, 1.6, 0)
		torch.light_energy = 1.4 + sin(clock * 17.0) * 0.15
		if torch_left <= 0.0:
			torch.queue_free()
			game._set_status_message("YOUR TORCH BURNED OUT")

func use_pond() -> void:
	if fishing == 2:
		fishing = 0
		give("raw_fish", 1)
		game._set_status_message("CAUGHT A FISH!")
	elif fishing == 1:
		fishing = 0
		game._set_status_message("PULLED TOO EARLY")
	elif count("fishing_rod") > 0:
		fishing = 1
		fish_timer = randf_range(3.0, 8.0)
	else:
		drink_dirty()

func drink_dirty() -> void:
	game.hydration = minf(100.0, game.hydration + 12.0)
	if randf() < 0.25:
		game._damage(8.0, "Sickness from dirty water")
		game._set_status_message("THAT WATER MADE YOU ILL. BOIL IT AT A FIRE")
	else:
		game._set_status_message("DRANK DIRTY WATER  +12")
	game._update_survival()

func make_campfire(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.add_to_group("survival_use")
	body.set_meta("use", "fire")
	_solid(body, Vector3(1.0, 0.5, 1.0), Vector3(0, 0.25, 0), Color(0.2, 0.09, 0.03), Color(0.9, 0.32, 0.03))
	root.add_child(body)
	var light := OmniLight3D.new()
	light.position.y = 1.0
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 1.6
	light.omni_range = 9.0
	root.add_child(light)
	fires.append(root)

func make_bed(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.add_to_group("survival_use")
	body.set_meta("use", "bed")
	_solid(body, Vector3(0.9, 0.35, 1.8), Vector3(0.7, 0.3, 0.3), Color(0.12, 0.14, 0.09), Color.BLACK)
	root.add_child(body)
	shelters.append(root)

func make_trap(root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.add_to_group("survival_use")
	body.set_meta("use", "trap")
	body.set_meta("ready_at", clock + 90.0)
	_solid(body, Vector3(0.9, 0.4, 0.9), Vector3(0, 0.2, 0), Color(0.3, 0.2, 0.08), Color.BLACK)
	root.add_child(body)

func _solid(body: StaticBody3D, size: Vector3, offset: Vector3, color: Color, glow: Color) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = offset
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.position = offset
	mesh.material_override = game._material(color, 0.0, 0.9, glow)
	body.add_child(mesh)

func use(target: Node) -> void:
	match str(target.get_meta("use")):
		"fire":
			_open("CAMPFIRE", [
				["Cook fish (%d raw)" % count("raw_fish"), _convert.bind("raw_fish", "cooked_fish")],
				["Cook meat (%d raw)" % count("raw_meat"), _convert.bind("raw_meat", "cooked_meat")],
				["Boil water", _boil]])
		"bed":
			_open("SHELTER", [["Sleep until morning", _sleep]])
		"trap":
			if clock < float(target.get_meta("ready_at")):
				game._set_status_message("THE TRAP IS STILL EMPTY")
			else:
				target.set_meta("ready_at", clock + 90.0)
				give("raw_meat", 1)
				game._set_status_message("TRAP CAUGHT SOMETHING  +1 MEAT")

func _convert(raw: String, cooked: String) -> void:
	if count(raw) <= 0:
		game._set_status_message("NOTHING TO COOK")
		return
	give(raw, -1)
	give(cooked, 1)
	game._set_status_message("%s READY" % str(NAMES[cooked]).to_upper())

func _boil() -> void:
	if count("boiled_water") >= 3:
		game._set_status_message("YOU CAN ONLY CARRY 3")
		return
	give("boiled_water", 1)
	game._set_status_message("BOILED WATER +1")

func _sleep() -> void:
	close()
	var cycle := DAY_SECONDS + NIGHT_SECONDS
	clock = (floorf(clock / cycle) + 1.0) * cycle
	game.health = 100.0
	game._damage(0.0, "")
	game.hunger = maxf(5.0, game.hunger - 15.0)
	game.hydration = maxf(5.0, game.hydration - 15.0)
	game._update_survival()
	SaveManager.set_world_flag("clock", clock)
	SaveManager.save_game()
	game._set_status_message("YOU SLEPT. HEALTH RESTORED. GAME SAVED")

func open_bag() -> void:
	if game.paused or game.survival_dead:
		return
	var rows: Array = []
	if count("fishing_rod") == 0:
		rows.append(["Make fishing rod (3 timber)", _craft.bind("fishing_rod", 3)])
	if torch_left <= 0.0:
		rows.append(["Light a torch (2 timber)", _light_torch])
	for item in NAMES:
		if count(item) > 0:
			var verb := "Drink" if item == "boiled_water" else "Eat"
			rows.append(["%s %s (%d)" % [verb, str(NAMES[item]).to_lower(), count(item)], _consume.bind(item)])
	_open("BAG  |  Timber: %d" % count("timber"), rows)

func _craft(item: String, cost: int) -> void:
	if count("timber") < cost:
		game._set_status_message("NOT ENOUGH TIMBER")
		return
	give("timber", -cost)
	give(item, 1)
	close()
	game._set_status_message("FISHING ROD MADE. GO TO THE POND")

func _light_torch() -> void:
	if count("timber") < 2:
		game._set_status_message("NOT ENOUGH TIMBER")
		return
	give("timber", -2)
	torch = OmniLight3D.new()
	torch.light_color = Color(1.0, 0.62, 0.28)
	torch.omni_range = 11.0
	add_child(torch)
	torch_left = 120.0
	close()

func _consume(item: String) -> void:
	give(item, -1)
	match item:
		"boiled_water":
			game.hydration = minf(100.0, game.hydration + 30.0)
		"cooked_fish":
			game.hunger = minf(100.0, game.hunger + 40.0)
		"cooked_meat":
			game.hunger = minf(100.0, game.hunger + 35.0)
		_:
			game.hunger = minf(100.0, game.hunger + 10.0)
			if randf() < 0.5:
				game._damage(10.0, "Food poisoning")
	game._update_survival()
	close()

func _open(title: String, rows: Array) -> void:
	close()
	panel = PanelContainer.new()
	panel.add_to_group("touch_ui")
	layer.add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.1
	panel.anchor_bottom = 0.1
	panel.offset_left = -190
	panel.offset_right = 190
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var heading := Label.new()
	heading.text = title
	stack.add_child(heading)
	rows.append(["Close", close])
	for row in rows:
		var button := Button.new()
		button.text = row[0]
		button.custom_minimum_size = Vector2(360, 46)
		button.pressed.connect(row[1])
		stack.add_child(button)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func close() -> void:
	if is_instance_valid(panel):
		panel.queue_free()
	panel = null
	if not game.mobile_controls:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
