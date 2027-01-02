extends Node3D

const SURFACE_SHADER := preload("res://shaders/facility_surface.gdshader")
const PLAYER_SCENE := preload("res://scenes/player.tscn")
var player: CharacterBody3D
var hud_label: Label
var pause_layer: Control
var paused := false
var autosave_elapsed := 0.0
var mobile_controls := false
const FACILITY_MAP_SCRIPT := preload("res://scripts/facility_map.gd")
var objective_label: Label
var status_message_label: Label
var status_message_time := 0.0
var stamina_bar: ProgressBar
var sprint_button: Button
var hunger := 100.0
var hydration := 100.0
var survival_elapsed := 0.0
var exhaustion_seconds := 0.0
var survival_dead := false
var health := 100.0
var health_label: Label
var wood_sound: AudioStreamPlayer
var next_shot := 0.0
var attack_wait := 0.0
var attacking := false
var surge_time := 0.0
var ability_wait := 0.0
var ability_button: Button
var revived := false
var survival_label: Label
var building_panel: PanelContainer
var placed_structures: Array = []
const SURVIVAL_SCRIPT := preload("res://scripts/survival.gd")
const BODY_SCRIPT := preload("res://scripts/body.gd")
const PROPS := preload("res://scripts/props.gd")
const ULTRA := preload("res://scripts/ultra.gd")
const TEXTURES := preload("res://scripts/textures.gd")
const DECOR := preload("res://scripts/decor.gd")
const UI := preload("res://scripts/ui.gd")
const SOUND := preload("res://scripts/sound.gd")
const DIFFICULTY := preload("res://scripts/difficulty.gd")
const ARROW := preload("res://scripts/arrow.gd")
var sky_material: ShaderMaterial
var survival: Node3D
var body_model: Node3D
var night_environment: Environment
var death_reason := ""
var leaving := false
var torch_light: SpotLight3D
const WILDS_SCRIPT := preload("res://scripts/wilds.gd")
const LEVELS_SCRIPT := preload("res://scripts/levels.gd")
var wilds: Node3D
var levels: Node3D
const INVENTORY_SCRIPT := preload("res://scripts/inventory.gd")
const ATMOSPHERE := preload("res://scripts/atmosphere.gd")
const EXIT_DOOR := preload("res://scripts/exit_door.gd")
const ITEMS := preload("res://scripts/items.gd")
var backpack: CanvasLayer
var moon: DirectionalLight3D

func _ready() -> void:
	if SaveManager.current_save.is_empty():
		SaveManager.load_game()
	var chapter := int(SaveManager.current_save.get("chapter", 1))
	get_tree().root.theme = UI.theme()
	UI.overlay(self, preload("res://shaders/post.gdshader"), 0)
	add_child(SOUND.ambient(chapter == 2))
	_spawn_player()
	body_model = BODY_SCRIPT.new()
	player.add_child(body_model)
	# Keep the camera active while preventing movement before collision exists.
	player.set_physics_process(false)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	var camera := player.get_node_or_null("Camera3D") as Camera3D
	if is_instance_valid(camera):
		camera.make_current()
	mobile_controls = _is_mobile_device()
	_build_hud()
	_refresh_objective_hud()
	_set_status_message("BUILDING WORLD...")
	if chapter == 1:
		_build_environment()
	# Present a visible, lit arrival area before any expensive map work.
	_build_arrival_preview()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if chapter == 2:
		_build_outdoor_environment()
		wilds = WILDS_SCRIPT.new()
		add_child(wilds)
		await wilds.build(self)
		if not is_inside_tree():
			return
		player.position.y = wilds.height_at(player.position.x, player.position.z) + 0.2
		_build_survival_supplies()
		survival = SURVIVAL_SCRIPT.new()
		add_child(survival)
		survival.setup(self)
		_restore_structures()
		wood_sound = AudioStreamPlayer.new()
		wood_sound.stream = SOUND.knock()
		add_child(wood_sound)
	elif chapter >= 3:
		levels = LEVELS_SCRIPT.new()
		add_child(levels)
		await levels.build(self, chapter)
		if not is_inside_tree():
			return
		torch_light.visible = true
		torch_light.spot_range = 40.0
		torch_light.spot_angle = 38.0
		torch_light.light_energy = 3.0
		if is_instance_valid(camera):
			camera.far = maxf(camera.far, 200.0)
	else:
		await _build_facility_map()
		torch_light.visible = true
		DECOR.facility(self)
		DECOR.dust(player)
		_build_spawn_console()
		_build_spawn_rear_hub()
		_build_chapter_objectives()
		for i in range(16):
			PROPS.spawn(self, Vector3(-2.2 if i % 2 == 0 else 2.2, 0.6, -5.0 - i * 10.0), i % 3 == 0, Color(0.16, 0.17, 0.18))
	backpack.select(backpack.selected)
	apply_set_bonus()
	var air: Node3D = ATMOSPHERE.new()
	add_child(air)
	air.setup(self, chapter)
	_build_loot(chapter)
	var preview := get_node_or_null("ArrivalPreview")
	if is_instance_valid(preview):
		preview.queue_free()
	player.set_physics_process(true)
	player.set_process_input(true)
	player.set_process_unhandled_input(true)
	if is_instance_valid(camera):
		camera.make_current()
	_set_status_message("WORLD READY")
	SaveManager.apply_frame_limit()
	if chapter == 1 and bool(SaveManager.current_save.get("world_flags", {}).get("play_intro", false)):
		SaveManager.set_world_flag("play_intro", false)

func _build_arrival_preview() -> void:
	var preview := Node3D.new()
	preview.name = "ArrivalPreview"
	add_child(preview)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.22, 0.23, 0.22)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.32, 0.30, 0.26)
	wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.85, 0.55, 0.25)
	var p := player.position
	_add_box(preview, "Floor", Vector3(8, 0.15, 10), p + Vector3(0, -0.18, -2), floor_mat)
	_add_box(preview, "Wall", Vector3(8, 4, 0.15), p + Vector3(0, 1.8, -6), wall_mat)
	_add_box(preview, "Light", Vector3(2, 0.12, 0.1), p + Vector3(0, 2.8, -5.8), glow)

func _process(delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(stamina_bar):
		stamina_bar.value = float(player.get("stamina"))
	if status_message_time > 0.0:
		status_message_time = maxf(0.0, status_message_time - delta)
		if status_message_time == 0.0 and is_instance_valid(status_message_label):
			status_message_label.text = ""
	if is_instance_valid(player) and player.global_position.y < -12.0:
		var back := Vector3(0, 0.2, 0)
		if wilds != null and not wilds.heights.is_empty():
			back = player.global_position.clamp(Vector3(-380, 0, -620), Vector3(380, 0, 20))
			back.y = wilds.height_at(back.x, back.z) + 0.5
		player.global_position = back
		player.velocity = Vector3.ZERO
		player.set("fall_tracking", false)
	if not paused:
		if int(SaveManager.current_save.get("chapter", 1)) == 2:
			_update_exhaustion(delta)
			if survival_dead: return
			survival_elapsed += delta
			if survival_elapsed >= 10.0:
				survival_elapsed = 0.0
				hunger = maxf(0.0, hunger - 0.25 * DIFFICULTY.value("drain"))
				hydration = maxf(0.0, hydration - 0.4 * DIFFICULTY.value("drain"))
				_update_survival()
		SaveManager.add_play_time(delta)
		next_shot = maxf(0.0, next_shot - delta)
		attack_wait = maxf(0.0, attack_wait - delta)
		surge_time = maxf(0.0, surge_time - delta)
		ability_wait = maxf(0.0, ability_wait - delta)
		if attacking and attack_wait <= 0.0:
			attack()
		update_ability_button()
		if health < 100.0 and health > 0.0 and is_instance_valid(backpack) and backpack.worn().has("red_mail"):
			_set_health(health + delta)
		autosave_elapsed += delta
		if autosave_elapsed >= 20.0:
			autosave_elapsed = 0.0
			if is_instance_valid(player):
				SaveManager.save_player_position(player.global_position)

func _is_mobile_device() -> bool:
	var platform := OS.get_name().to_lower()
	var display := DisplayServer.get_name().to_lower()
	return platform in ["android", "ios"] or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.014, 0.022)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.3, 0.36, 0.46)
	var brightness := float(SaveManager.get_setting("brightness", 1.0))
	environment.ambient_light_energy = 0.75 * brightness
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.012, 0.018, 0.028)
	environment.fog_density = 0.018
	world.environment = environment
	if SaveManager.get_graphics_preset() == "Ultra":
		ULTRA.environment(environment)
	add_child(world)

func _material(color: Color, metallic := 0.0, roughness := 0.8, emission := Color.BLACK, kind := "panel") -> Material:
	var material := ShaderMaterial.new()
	material.set_shader_parameter("detail_tex", TEXTURES.surface(kind))
	material.set_shader_parameter("tex_scale", 0.35 if kind == "panel" else 0.6)
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("metalness", metallic)
	material.set_shader_parameter("surface_roughness", roughness)
	material.set_shader_parameter("glow_color", emission)
	return material

func _add_box(parent: Node3D, label: String, size: Vector3, position: Vector3, material: Material, collision := false) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	if collision:
		var body := StaticBody3D.new()
		body.position = position
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)

func _build_facility_map() -> void:
	var facility := Node3D.new()
	facility.name = "FacilityMap"
	add_child(facility)
	facility.set_script(FACILITY_MAP_SCRIPT)
	await facility.call("build", SURFACE_SHADER, SaveManager.get_graphics_preset(), float(SaveManager.get_setting("brightness", 1.0)))

func _build_spawn_console() -> void:
	# A standing terminal against the left wall, out of the way.
	var console := StaticBody3D.new()
	console.name = "SpawnWelcomeConsole"
	console.position = Vector3(-3.35, 0.0, -3.2)
	console.add_to_group("interactable")
	console.set_meta("interaction_text", "INTAKE TERMINAL — SUBJECT ARRIVED 00:47. VEHICLE COLLISION. DO NOT TELL HIM.")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.7, 1.7, 1.2)
	shape_node.shape = shape
	shape_node.position.y = 0.85
	console.add_child(shape_node)
	add_child(console)
	var metal := _material(Color(0.05, 0.06, 0.07), 0.6, 0.4)
	_add_box(console, "Foot", Vector3(0.5, 0.06, 1.0), Vector3(0, 0.03, 0), metal)
	_add_box(console, "Pillar", Vector3(0.18, 0.95, 0.3), Vector3(-0.1, 0.5, 0), metal)
	_add_box(console, "Desk", Vector3(0.6, 0.08, 1.15), Vector3(0.03, 1.0, 0), metal)
	_add_box(console, "Screen", Vector3(0.08, 0.55, 0.9), Vector3(-0.2, 1.4, 0), metal)
	_add_box(console, "Glass", Vector3(0.02, 0.45, 0.8), Vector3(-0.15, 1.4, 0), _material(Color(0.02, 0.12, 0.13), 0.2, 0.2, Color(0.03, 0.22, 0.22)))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.5, 1.5, 0)
	lamp.light_color = Color(0.5, 0.85, 0.85)
	lamp.light_energy = 0.35
	lamp.omni_range = 3.0
	console.add_child(lamp)

func _build_spawn_rear_hub() -> void:
	# Extend the intake side of spawn into a complete, walkable arrival hall.
	var floor_mat := _material(Color(0.075, 0.105, 0.12), 0.32, 0.5)
	var wall_mat := _material(Color(0.095, 0.13, 0.145), 0.25, 0.78)
	var metal := _material(Color(0.025, 0.042, 0.052), 0.7, 0.32)
	var glow := _material(Color(0.14, 0.17, 0.18), 0.1, 0.5, Color(0.12, 0.17, 0.2))
	_add_box(self, "RearHubFloor", Vector3(8.0, 0.32, 28.0), Vector3(0, -0.2, 22.0), floor_mat, true)
	_add_box(self, "RearHubCeiling", Vector3(8.0, 0.28, 28.0), Vector3(0, 4.72, 22.0), metal)
	_add_box(self, "RearHubBackWall", Vector3(8.0, 5.0, 0.3), Vector3(0, 2.3, 36.0), wall_mat, true)
	_add_box(self, "RearHubBulkheadFrame", Vector3(3.8, 4.2, 0.35), Vector3(0, 2.1, 35.6), metal)
	for i in range(7):
		var z := 10.0 + i * 4.0
		_add_box(self, "RearHubCeilingRib_%d" % i, Vector3(7.7, 0.12, 0.22), Vector3(0, 4.48, z), metal)
		_add_box(self, "RearHubFloorLight_%d" % i, Vector3(0.12, 0.035, 2.2), Vector3(-3.55, 0.0, z), glow)
		_add_box(self, "RearHubFloorLightR_%d" % i, Vector3(0.12, 0.035, 2.2), Vector3(3.55, 0.0, z), glow)
	for i in range(3):
		var pillar_z: float = [15.0, 21.0, 25.0][i]
		_add_box(self, "RearHubPillarL_%d" % i, Vector3(0.48, 4.6, 0.6), Vector3(-3.55, 2.2, pillar_z), metal)
		_add_box(self, "RearHubPillarR_%d" % i, Vector3(0.48, 4.6, 0.6), Vector3(3.55, 2.2, pillar_z), metal)
	var alarm := OmniLight3D.new()
	alarm.name = "RearHubAlarm"
	alarm.position = Vector3(0, 3.8, 28.0)
	alarm.light_color = Color(0.9, 0.08, 0.035)
	alarm.light_energy = 0.0
	alarm.omni_range = 10.0
	add_child(alarm)

func _build_outdoor_environment() -> void:
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.72)
	env.ambient_light_energy = 0.95
	night_environment = env
	if SaveManager.get_graphics_preset() == "Ultra":
		ULTRA.environment(env)
	env.fog_enabled = true
	env.fog_light_color = Color(0.52, 0.55, 0.55)
	env.fog_density = 0.0048
	env.fog_sky_affect = 0.0
	sky_material = ShaderMaterial.new()
	sky_material.shader = preload("res://shaders/sky.gdshader")
	sky_material.set_shader_parameter("sun_dir", ATMOSPHERE.SUN.normalized())
	var sky_resource := Sky.new()
	sky_resource.sky_material = sky_material
	sky_resource.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky_resource
	env.background_mode = Environment.BG_SKY
	sky.environment = env
	add_child(sky)
	moon = DirectionalLight3D.new()
	moon.basis = Basis.looking_at(-ATMOSPHERE.SUN.normalized())
	moon.light_color = Color(1.0, 0.88, 0.66)
	moon.light_energy = 1.35
	moon.shadow_enabled = SaveManager.get_graphics_preset() != "Battery Saver"
	moon.directional_shadow_max_distance = 55.0
	add_child(moon)
	var camera := player.get_node("Camera3D") as Camera3D
	camera.far = 1400.0

# Fade to black, then reload into the next chapter.
func _advance_chapter(chapter: int, title: String, checkpoint: String, tint := Color.BLACK) -> void:
	if leaving:
		return
	leaving = true
	SaveManager.set_checkpoint(chapter, title, checkpoint, Vector3.ZERO)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(tint.r, tint.g, tint.b, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.7)
	tween.tween_callback(func() -> void: get_tree().reload_current_scene.call_deferred())

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	player.connect("fall_damaged", _on_fall_damage)
	var data := SaveManager.load_game()
	var spawn := Vector3(0, 0, 0)
	var chapter := int(SaveManager.current_save.get("chapter", 1))
	if chapter == 4:
		spawn = Vector3(0, 0, 56)
	if not data.is_empty():
		var saved := Vector3(float(data.get("position_x", 0.0)), float(data.get("position_y", 0.0)), float(data.get("position_z", 0.0)))
		# Recover safely if an older save stored a position outside the built level.
		if chapter == 1 and absf(saved.x) <= 19.0 and saved.y >= -0.5 and saved.y <= 2.0 and saved.z >= -158.0 and saved.z <= 35.0:
			spawn = saved
		elif chapter == 2 and absf(saved.x) < 395.0 and saved.z > -632.0 and saved.z < 35.0:
			spawn = saved
	player.position = spawn
	if data.is_empty() or spawn == Vector3.ZERO:
		SaveManager.save_player_position(spawn)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GameHUD"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	layer.add_child(panel)
	var hud_stack := VBoxContainer.new()
	hud_stack.add_theme_constant_override("separation", 5)
	panel.add_child(hud_stack)
	hud_label = Label.new()
	var chapter_number := int(SaveManager.current_save.get("chapter", 1))
	var chapter_title: String = ["CHAPTER 01  //  THE INCIDENT", "CHAPTER 02  //  THE OUTSIDE", "CHAPTER 03  //  THE TUNNELS", "CHAPTER 04  //  THE COLOSSUS"][clampi(chapter_number, 1, 4) - 1]
	hud_label.text = chapter_title
	hud_label.add_theme_color_override("font_color", Color(0.82, 0.79, 0.70))
	hud_stack.add_child(hud_label)
	objective_label = Label.new()
	objective_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))
	hud_stack.add_child(objective_label)
	status_message_label = Label.new()
	status_message_label.add_theme_color_override("font_color", Color(0.84, 0.80, 0.70))
	hud_stack.add_child(status_message_label)
	health_label = Label.new()
	health_label.text = "HEALTH 100%"
	hud_stack.add_child(health_label)
	stamina_bar = ProgressBar.new()
	stamina_bar.custom_minimum_size = Vector2(190, 12)
	stamina_bar.max_value = 100.0
	stamina_bar.value = 100.0
	stamina_bar.show_percentage = false
	hud_stack.add_child(stamina_bar)
	if int(SaveManager.current_save.get("chapter", 1)) == 2:
		survival_label = Label.new()
		hud_stack.add_child(survival_label)
		_update_survival()
	_build_inventory_hud(layer)
	ability_button = Button.new()
	ability_button.anchor_left = 1.0
	ability_button.anchor_right = 1.0
	ability_button.anchor_top = 1.0
	ability_button.anchor_bottom = 1.0
	ability_button.offset_left = -268
	ability_button.offset_right = -146
	ability_button.offset_top = -246
	ability_button.offset_bottom = -178
	ability_button.add_to_group("touch_ui")
	ability_button.pressed.connect(use_ability)
	ability_button.hide()
	layer.add_child(ability_button)
	torch_light = ULTRA.flashlight(player.get_node("Camera3D"))
	torch_light.shadow_enabled = SaveManager.get_graphics_preset() == "Ultra"
	var light_button := Button.new()
	light_button.text = "LIGHT"
	light_button.anchor_left = 1.0
	light_button.anchor_right = 1.0
	light_button.offset_left = -150
	light_button.offset_right = -18
	light_button.offset_top = 240
	light_button.offset_bottom = 284
	light_button.add_to_group("touch_ui")
	light_button.pressed.connect(func() -> void: torch_light.visible = not torch_light.visible)
	layer.add_child(light_button)
	if int(SaveManager.current_save.get("chapter", 1)) == 2:
		_build_construction_hud(layer)
	# Add touch controls last so they render above every other HUD element.
	if mobile_controls:
		_build_mobile_controls(layer)

func _build_mobile_controls(layer: CanvasLayer) -> void:
	var joystick := preload("res://scripts/touch_joystick.gd").new()
	joystick.name = "MobileMoveJoystick"
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.position = Vector2(28, -190)
	joystick.size = Vector2(164, 164)
	joystick.custom_minimum_size = Vector2(164, 164)
	joystick.z_index = 100
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	joystick.add_to_group("touch_ui")
	layer.add_child(joystick)

	var jump_button := Button.new()
	jump_button.name = "MobileJumpButton"
	jump_button.text = "JUMP"
	jump_button.custom_minimum_size = Vector2(104, 76)
	jump_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump_button.position = Vector2(-132, -112)
	jump_button.size = Vector2(104, 76)
	jump_button.z_index = 100
	jump_button.add_to_group("touch_ui")
	layer.add_child(jump_button)
	jump_button.pressed.connect(func() -> void:
		if is_instance_valid(player) and not paused and (not is_instance_valid(backpack) or not backpack.is_open()):
			player.set("jump_requested", true)
	)

	sprint_button = Button.new()
	sprint_button.name = "MobileSprintButton"
	sprint_button.text = "SPRINT"
	sprint_button.custom_minimum_size = Vector2(112, 64)
	sprint_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_button.position = Vector2(-132, -284)
	sprint_button.size = Vector2(112, 64)
	sprint_button.z_index = 100
	sprint_button.add_to_group("touch_ui")
	layer.add_child(sprint_button)
	sprint_button.button_down.connect(func() -> void:
		if is_instance_valid(player): player.set("sprint_requested", true)
	)
	sprint_button.button_up.connect(func() -> void:
		if is_instance_valid(player): player.set("sprint_requested", false)
	)
	var use_button := Button.new()
	use_button.name = "MobileUseButton"
	use_button.text = "USE"
	use_button.custom_minimum_size = Vector2(104, 64)
	use_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	use_button.position = Vector2(-132, -198)
	use_button.size = Vector2(104, 64)
	use_button.z_index = 100
	use_button.add_to_group("touch_ui")
	layer.add_child(use_button)
	use_button.pressed.connect(_use_focused_object)

	# Hold ATTACK to keep swinging.
	var attack_button := Button.new()
	attack_button.name = "MobileAttackButton"
	attack_button.text = "ATTACK"
	attack_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	attack_button.position = Vector2(-268, -164)
	attack_button.size = Vector2(122, 122)
	attack_button.z_index = 100
	attack_button.add_to_group("touch_ui")
	layer.add_child(attack_button)
	attack_button.button_down.connect(func() -> void:
		attacking = true
		attack())
	attack_button.button_up.connect(func() -> void: attacking = false)

	var pause_button := Button.new()
	pause_button.name = "MobilePauseButton"
	pause_button.text = "Ⅱ"
	pause_button.custom_minimum_size = Vector2(58, 52)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.position = Vector2(-76, 18)
	pause_button.size = Vector2(58, 52)
	pause_button.z_index = 100
	pause_button.add_to_group("touch_ui")
	layer.add_child(pause_button)
	pause_button.pressed.connect(_open_pause_menu)

func _use_focused_object() -> void:
	if paused or not is_instance_valid(player):
		return
	var camera := player.get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		return
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin - camera.global_transform.basis.z * 6.0)
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target: Node = null if hit.is_empty() else hit.get("collider") as Node
	var useful := target != null and (target.is_in_group("tree") or target.is_in_group("resource_node") or target.is_in_group("survival_use") or target.is_in_group("action") or target.is_in_group("log") or target.is_in_group("interactable"))
	if target == null:
		body_model.use_animation(true)
		return
	body_model.use_animation(not useful)
	if target != null and target.is_in_group("tree"):
		_punch_tree(hit["position"])
	elif target != null and target.is_in_group("resource_node"):
		_gather(target)
	elif target != null and target.is_in_group("action"):
		var action: Callable = target.get_meta("action")
		action.call()
	elif target != null and target.is_in_group("survival_use"):
		survival.use(target)
	elif target != null and target.is_in_group("log"):
		survival.give("timber", 1)
		target.queue_free()
		_set_status_message("PICKED UP A LOG  +1 TIMBER")
	elif target != null and target.is_in_group("interactable"):
		_set_status_message(str(target.get_meta("interaction_text", "INTERACTION COMPLETE")))
	else:
		pass

func attack() -> void:
	if paused or survival_dead or leaving or not player.is_physics_processing() or attack_wait > 0.0 or backpack.is_open():
		return
	var held: String = backpack.held()
	if ITEMS.BOWS.has(held):
		attack_wait = 0.65
		_shoot(held)
		return
	attack_wait = float(ITEMS.MELEE.get(held, [0, 0.5])[1]) * (0.65 if surge_time > 0.0 else 1.0)
	var delay: float = body_model.attack(held)
	get_tree().create_timer(delay, false).timeout.connect(_land_attack.bind(held))

# The moment the swing connects.
func _land_attack(held: String) -> void:
	if survival_dead or not is_instance_valid(player):
		return
	if held == "cyan_blade":
		ARROW.fire(self, 2 * power(), Color(0.25, 0.7, 1.0), true)
	var camera: Camera3D = player.camera
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_transform.basis.z * 4.8)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		wood_sound_play(2.6)
		return
	var target := hit["collider"] as Node
	body_model.shake = maxf(body_model.shake, 0.12)
	if target.is_in_group("tree"):
		_punch_tree(hit["position"])
	elif target.is_in_group("strike"):
		(target.get_meta("action") as Callable).call()
	elif target.is_in_group("resource_node") and str(target.get_meta("kind")) in ["timber", "stone", "pebbles"]:
		_gather(target)
	elif target is RigidBody3D:
		(target as RigidBody3D).apply_central_impulse(-camera.global_transform.basis.z * 30.0)
		wood_sound_play(1.3)
	else:
		_chips(hit["position"])
		wood_sound_play(1.5)

# Damage multiplier from Blood Surge.
func power() -> int:
	return 2 if surge_time > 0.0 else 1

func use_ability() -> void:
	var held: String = backpack.held()
	if paused or survival_dead or ability_wait > 0.0 or not ITEMS.ABILITIES.has(held):
		return
	body_model.play("surge")
	if ITEMS.ABILITIES[held] == "STORM":
		ability_wait = 14.0
		for i in range(6):
			var shot: Node3D = ARROW.fire(self, power(), Color(0.3, 0.75, 1.0), false)
			var side := (i - 2.5) / 2.5
			shot.velocity = shot.velocity.normalized().rotated(Vector3.UP, side * 0.55) * 34.0 + Vector3(0, 7.0 - absf(side) * 4.0, 0)
			shot.seek = true
		_set_status_message("CYAN STORM")
	else:
		ability_wait = 22.0
		surge_time = 8.0
		_set_health(health + 40.0)
		_set_status_message("BLOOD SURGE  +40 HEALTH, DOUBLE DAMAGE")
	wood_sound_play(0.35)
	update_ability_button()

func update_ability_button() -> void:
	if not is_instance_valid(ability_button) or not is_instance_valid(backpack):
		return
	var held: String = backpack.held()
	ability_button.visible = ITEMS.ABILITIES.has(held) and not backpack.is_open()
	if ability_button.visible:
		var name: String = ITEMS.ABILITIES[held]
		ability_button.text = name if ability_wait <= 0.0 else "%s %d" % [name, ceili(ability_wait)]
		ability_button.disabled = ability_wait > 0.0

# A full set of one ore changes how you move.
func apply_set_bonus() -> void:
	if not is_instance_valid(player) or not is_instance_valid(backpack):
		return
	var swift: bool = backpack.full_set("cyan")
	player.walk_speed = 5.2 if swift else 4.2
	player.sprint_speed = 9.0 if swift else 7.2
	player.stamina_drain = 0.0 if swift else 28.0

func _shoot(bow: String) -> void:
	if next_shot > 0.0:
		return
	if backpack.count("arrow") <= 0:
		_set_status_message("OUT OF ARROWS. CRAFT MORE OR FIND A QUIVER")
		return
	next_shot = 0.6
	backpack.add("arrow", -1)
	var stats: Array = ITEMS.BOWS[bow]
	body_model.play("draw")
	ARROW.fire(self, int(stats[0]) * power(), stats[1], false, float(stats[2]))
	wood_sound_play(1.9)

func wood_sound_play(pitch: float) -> void:
	if wood_sound == null:
		wood_sound = AudioStreamPlayer.new()
		wood_sound.stream = SOUND.knock()
		add_child(wood_sound)
	wood_sound.pitch_scale = pitch
	wood_sound.play()


# Any tree gives timber. Bare hands pay for it in skin; the hatchet does not.
func _punch_tree(at: Vector3) -> void:
	if Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length() > 4.0:
		_set_status_message("GET CLOSER TO THE TREE")
		return
	var held: String = backpack.held()
	var axe: bool = ITEMS.is_kind(held, "axe")
	var amount := (3 if held == "hatchet" else (2 if axe else 1)) * int(DIFFICULTY.value("gather"))
	var cost: float = DIFFICULTY.value("punch")
	survival.give("timber", amount)
	_chips(at)
	wood_sound.pitch_scale = randf_range(0.85, 1.15)
	wood_sound.play()
	var total := int(SaveManager.current_save.get("inventory", {}).get("timber", 0))
	if axe:
		_set_status_message("CHOP!  +%d TIMBER  (%d)" % [amount, total])
	else:
		_set_health(health - cost)
		_set_status_message("+%d TIMBER  (%d)   YOUR KNUCKLES HURT  -%.1f%%" % [amount, total, cost])
		if health <= 0.0:
			death_reason = "Punched one tree too many"
			_survival_death()

func _set_health(value: float) -> void:
	health = clampf(value, 0.0, 100.0)
	if is_instance_valid(health_label):
		# One decimal place, so small losses show.
		health_label.text = "HEALTH %s%%" % (str(int(health)) if is_equal_approx(health, roundf(health)) else "%.1f" % health)

func _chips(at: Vector3) -> void:
	var piece := BoxMesh.new()
	piece.size = Vector3(0.05, 0.02, 0.09)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.38, 0.2)
	piece.material = wood
	var burst := CPUParticles3D.new()
	burst.mesh = piece
	burst.amount = 14
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 0.7
	burst.spread = 70.0
	burst.initial_velocity_min = 1.0
	burst.initial_velocity_max = 3.0
	burst.gravity = Vector3(0, -9, 0)
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	get_tree().create_timer(1.5, false).timeout.connect(burst.queue_free)

func _build_chapter_objectives() -> void:
	var inventory: Dictionary = SaveManager.current_save.get("inventory", {})
	if int(inventory.get("security_keycard", 0)) <= 0:
		var pickup := Area3D.new()
		pickup.name = "SecurityKeycardPickup"
		pickup.position = Vector3(-10.0, 1.1, -7.0)
		pickup.collision_layer = 0
		pickup.collision_mask = 1
		var pickup_shape := CollisionShape3D.new()
		var pickup_sphere := SphereShape3D.new()
		pickup_sphere.radius = 1.25
		pickup_shape.shape = pickup_sphere
		pickup.add_child(pickup_shape)
		var card := MeshInstance3D.new()
		var card_mesh := BoxMesh.new()
		card_mesh.size = Vector3(0.62, 0.06, 0.38)
		card.mesh = card_mesh
		card.position = Vector3(0.0, 0.18, 0.0)
		card.material_override = _material(Color(0.1, 0.45, 0.5), 0.2, 0.4, Color(0.05, 0.3, 0.35))
		pickup.add_child(card)
		var card_label := Label3D.new()
		card_label.text = "SECURITY"
		card_label.font_size = 24
		card_label.pixel_size = 0.004
		card_label.position = Vector3(0.0, 0.28, 0.0)
		card_label.modulate = Color(0.88, 0.92, 0.82)
		pickup.add_child(card_label)
		add_child(pickup)
		pickup.body_entered.connect(_on_keycard_body_entered.bind(pickup))
	var door: Node3D = EXIT_DOOR.new()
	add_child(door)
	door.setup(self)

func _on_keycard_body_entered(body: Node3D, pickup: Area3D) -> void:
	if body != player:
		return
	SaveManager.set_inventory_item("security_keycard", 1)
	SaveManager.set_objective_state("find_security_keycard", true)
	pickup.queue_free()
	_refresh_inventory_panel()
	_refresh_objective_hud()
	_set_status_message("SECURITY KEYCARD ACQUIRED")

func escape_facility() -> void:
	SaveManager.set_objective_state("reach_exit", true)
	SaveManager.set_world_flag("chapter_1_complete", true)
	_advance_chapter(2, "The Outside", "forest_entry", Color.WHITE)

func _refresh_objective_hud() -> void:
	if not is_instance_valid(objective_label):
		return
	var inventory: Dictionary = SaveManager.current_save.get("inventory", {})
	var flags: Dictionary = SaveManager.current_save.get("world_flags", {})
	var chapter := int(SaveManager.current_save.get("chapter", 1))
	if chapter == 2:
		objective_label.text = "OBJECTIVE  //  Find the three power core parts"
	elif chapter >= 3:
		objective_label.text = "OBJECTIVE  //  Go into the mountain"
	elif bool(flags.get("chapter_1_complete", false)):
		objective_label.text = "OBJECTIVE COMPLETE  //  CHAPTER 01"
	elif int(inventory.get("security_keycard", 0)) > 0:
		objective_label.text = "OBJECTIVE  //  Reach the exit bulkhead"
	else:
		objective_label.text = "OBJECTIVE  //  Find the security keycard"

func _set_status_message(message: String) -> void:
	if is_instance_valid(status_message_label):
		status_message_label.text = message
		status_message_time = 4.0

func _unhandled_input(event: InputEvent) -> void:
	# Mouse and keyboard: click to attack, Q for the ability.
	if not mobile_controls:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			attacking = event.pressed and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
			if attacking:
				attack()
		elif event is InputEventKey and event.pressed and event.keycode == KEY_Q:
			use_ability()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_I or event.keycode == KEY_TAB:
			_toggle_inventory()
			return
		if event.keycode >= KEY_1 and event.keycode <= KEY_5:
			_select_slot(event.keycode - KEY_1)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if not paused:
			_open_pause_menu()
		else:
			_close_pause_menu()

func _open_pause_menu() -> void:
	var joystick := get_tree().get_first_node_in_group("touch_joystick")
	if is_instance_valid(joystick):
		joystick.call("_reset")
	paused = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	pause_layer = Control.new()
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pause_layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(340, 0)
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	panel.add_child(stack)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	_add_pause_button(stack, "RESUME", _close_pause_menu)
	_add_pause_button(stack, "SAVE & MAIN MENU", _return_to_menu)
	_add_pause_button(stack, "QUIT GAME", func() -> void: get_tree().quit())

func _add_pause_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size.y = 48
	button.pressed.connect(callback)
	parent.add_child(button)

func _close_pause_menu() -> void:
	if is_instance_valid(pause_layer):
		pause_layer.queue_free()
	paused = false
	get_tree().paused = false
	if not mobile_controls:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _return_to_menu() -> void:
	if is_instance_valid(player):
		SaveManager.save_player_position(player.global_position)
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _notification(what: int) -> void:
	if (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED) and is_instance_valid(player):
		SaveManager.save_player_position(player.global_position)

func _build_grocery_intro_set() -> Node3D:
	var grocery := Node3D.new()
	grocery.name = "GroceryStoreIntroSet"
	grocery.position = Vector3(0, 0, 100)
	add_child(grocery)
	var floor_mat := _material(Color(0.22, 0.24, 0.22), 0.0, 0.92)
	var wall_mat := _material(Color(0.72, 0.69, 0.59), 0.0, 0.9)
	var shelf_mat := _material(Color(0.12, 0.15, 0.16), 0.55, 0.55)
	var sign_mat := _material(Color(0.08, 0.3, 0.18), 0.1, 0.5, Color(0.02, 0.12, 0.04))
	_add_box(grocery, "StoreFloor", Vector3(18, 0.35, 24), Vector3(0, -0.2, 0), floor_mat)
	_add_box(grocery, "StoreBackWall", Vector3(18, 5, 0.3), Vector3(0, 2.3, -12), wall_mat)
	_add_box(grocery, "StoreLeftWall", Vector3(0.3, 5, 24), Vector3(-9, 2.3, 0), wall_mat)
	_add_box(grocery, "StoreRightWall", Vector3(0.3, 5, 24), Vector3(9, 2.3, 0), wall_mat)
	_add_box(grocery, "StoreCeiling", Vector3(18, 0.25, 24), Vector3(0, 4.8, 0), wall_mat)
	_add_box(grocery, "GroceryStoreSign", Vector3(7.0, 0.8, 0.18), Vector3(0, 4.05, -11.7), sign_mat)
	var colors: Array[Color] = [Color(0.7, 0.12, 0.08), Color(0.9, 0.58, 0.08), Color(0.12, 0.48, 0.22), Color(0.12, 0.28, 0.72), Color(0.72, 0.68, 0.48)]
	for aisle in range(3):
		var x := -5.2 + aisle * 5.2
		_add_box(grocery, "AisleShelf_%d" % aisle, Vector3(2.4, 2.2, 10.5), Vector3(x, 1.1, -1.2), shelf_mat)
		for shelf_level in range(4):
			_add_box(grocery, "ShelfBoard_%d_%d" % [aisle, shelf_level], Vector3(2.55, 0.08, 10.8), Vector3(x, 0.35 + shelf_level * 0.55, -1.2), shelf_mat)
			for product_index in range(7):
				var product_mat := _material(colors[(aisle + shelf_level + product_index) % colors.size()], 0.0, 0.65)
				var product_x := x - 0.88 + (product_index % 4) * 0.55
				var product_z := -5.0 + float(product_index / 4) * 2.2
				_add_box(grocery, "GroceryProduct_%d_%d_%d" % [aisle, shelf_level, product_index], Vector3(0.38, 0.38, 0.42), Vector3(product_x, 0.62 + shelf_level * 0.55, product_z), product_mat)
	_add_box(grocery, "CheckoutCounter", Vector3(3.6, 1.1, 1.4), Vector3(5.8, 0.55, 7.8), shelf_mat)
	_add_box(grocery, "CheckoutDisplay", Vector3(0.9, 0.6, 0.12), Vector3(5.8, 1.45, 7.0), sign_mat)
	for light_x in [-6.0, 0.0, 6.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(light_x, 4.35, 0)
		light.light_color = Color(0.88, 0.92, 0.82)
		light.light_energy = 1.25
		light.omni_range = 12.0
		grocery.add_child(light)
	# Small exterior road and parked car for the opening drive-away shots.
	var road_mat := _material(Color(0.035, 0.042, 0.045), 0.0, 0.98)
	var car_mat := _material(Color(0.025, 0.045, 0.052), 0.62, 0.28)
	var glass_mat := _material(Color(0.018, 0.065, 0.075), 0.45, 0.18, Color(0.005, 0.025, 0.03))
	_add_box(grocery, "StoreFrontApron", Vector3(22, 0.18, 16), Vector3(0, -0.22, 17), road_mat)
	_add_box(grocery, "ParkedCarBody", Vector3(2.25, 0.72, 4.6), Vector3(0, 0.62, 18), car_mat)
	_add_box(grocery, "ParkedCarCabin", Vector3(1.72, 0.78, 2.15), Vector3(0, 1.28, 17.75), glass_mat)
	for wheel_x in [-1.12, 1.12]:
		for wheel_z in [16.55, 19.45]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.38
			wheel_mesh.bottom_radius = 0.38
			wheel_mesh.height = 0.22
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(wheel_x, 0.38, wheel_z)
			wheel.rotation_degrees.z = 90.0
			wheel.material_override = _material(Color(0.012, 0.014, 0.016), 0.0, 0.95)
			grocery.add_child(wheel)
	for headlight_x in [-0.72, 0.72]:
		var headlight := OmniLight3D.new()
		headlight.position = Vector3(headlight_x, 0.78, 20.25)
		headlight.light_color = Color(0.72, 0.82, 0.9)
		headlight.light_energy = 0.7
		headlight.omni_range = 8.0
		grocery.add_child(headlight)
	for lamp_x in [-10.0, 10.0]:
		var street_lamp := OmniLight3D.new()
		street_lamp.position = Vector3(lamp_x, 4.2, 17.0)
		street_lamp.light_color = Color(0.72, 0.78, 0.72)
		street_lamp.light_energy = 0.5
		street_lamp.omni_range = 10.0
		grocery.add_child(street_lamp)
	return grocery

func _play_intro() -> void:
	# Keep the player locked until the full opening sequence hands control back.
	player.set_physics_process(false)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	var grocery := _build_grocery_intro_set()
	var cutscene_camera := Camera3D.new()
	cutscene_camera.name = "IntroCinematicCamera"
	cutscene_camera.fov = 68.0
	cutscene_camera.position = Vector3(0.0, 2.6, 128.0)
	add_child(cutscene_camera)
	cutscene_camera.look_at(Vector3(0.0, 1.0, 118.0), Vector3.UP)
	cutscene_camera.current = true

	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 10
	add_child(overlay_layer)
	var fade := ColorRect.new()
	fade.color = Color(0.0, 0.0, 0.0, 1.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(fade)
	var caption := Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color(0.72, 0.93, 0.94))
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_layer.add_child(caption)

	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 1.4)
	tween.tween_callback(func() -> void: caption.text = "11:47 PM  //  LAST-MINUTE GROCERIES")
	tween.tween_interval(3.0)

	# Slow establishing move toward the store entrance.
	tween.tween_property(cutscene_camera, "position", Vector3(0.0, 2.3, 121.5), 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		caption.text = "THE STORE IS ALMOST EMPTY."
		cutscene_camera.look_at(Vector3(-4.8, 1.5, 99.0), Vector3.UP)
	)
	tween.tween_property(cutscene_camera, "position", Vector3(-4.8, 2.2, 108.0), 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		caption.text = ""
		cutscene_camera.look_at(Vector3(5.8, 1.0, 107.8), Vector3.UP)
	)
	tween.tween_property(cutscene_camera, "position", Vector3(2.8, 2.0, 111.0), 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: caption.text = "A QUIET DRIVE HOME.")
	tween.tween_interval(2.8)

	# Leave the store and follow the road toward the parked car.
	tween.tween_property(cutscene_camera, "position", Vector3(4.5, 2.0, 124.0), 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		caption.text = ""
		cutscene_camera.look_at(Vector3(0.0, 0.9, 118.0), Vector3.UP)
	)
	tween.tween_property(cutscene_camera, "position", Vector3(1.8, 1.8, 117.0), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: caption.text = "SOMEWHERE ON THE ROAD...")
	tween.tween_interval(2.0)

	# A sudden impact is suggested with a camera jolt and hard cut, without graphic imagery.
	tween.tween_property(cutscene_camera, "position", Vector3(2.4, 2.8, 114.5), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(cutscene_camera, "rotation_degrees", Vector3(12.0, 0.0, 17.0), 0.18)
	tween.tween_property(fade, "color:a", 1.0, 0.55)
	tween.tween_callback(func() -> void:
		caption.text = ""
		grocery.queue_free()
		cutscene_camera.position = Vector3(0.0, 2.65, 15.5)
		cutscene_camera.rotation = Vector3.ZERO
		cutscene_camera.look_at(Vector3(0.0, 1.55, 0.0), Vector3.UP)
	)
	tween.tween_interval(2.2)
	tween.tween_callback(func() -> void: caption.text = "..."
	)
	tween.tween_interval(2.0)
	tween.tween_callback(func() -> void: caption.text = "RECOVERY BAY  //  SYSTEMS UNSTABLE")
	tween.tween_property(fade, "color:a", 0.0, 2.0)

	# The facility wakes around the player. Keep the distant corridor ominous.
	var alarm := get_node_or_null("RearHubAlarm") as OmniLight3D
	if is_instance_valid(alarm):
		tween.tween_property(alarm, "light_energy", 1.8, 0.35)
		tween.tween_property(alarm, "light_energy", 0.12, 0.45)
		tween.tween_property(alarm, "light_energy", 1.55, 0.3)
		tween.tween_property(alarm, "light_energy", 0.18, 0.55)
	tween.tween_interval(3.0)
	tween.tween_callback(func() -> void: caption.text = "WAKE UP.")
	tween.tween_interval(2.0)
	tween.tween_property(fade, "color:a", 1.0, 1.1)
	tween.tween_callback(func() -> void:
		cutscene_camera.current = false
		var player_camera := player.get_node_or_null("Camera3D") as Camera3D
		if is_instance_valid(player_camera):
			player_camera.current = true
		cutscene_camera.queue_free()
		overlay_layer.queue_free()
		player.set_physics_process(true)
		player.set_process_input(true)
		player.set_process_unhandled_input(true)
		SaveManager.set_world_flag("play_intro", false)
	)

func _build_inventory_hud(layer: CanvasLayer) -> void:
	backpack = INVENTORY_SCRIPT.new()
	add_child(backpack)
	backpack.setup(self)
	var open_button := Button.new()
	open_button.text = "BACKPACK" if mobile_controls else "BACKPACK [I]"
	open_button.add_to_group("touch_ui")
	layer.add_child(open_button)
	open_button.anchor_left = 1.0
	open_button.anchor_right = 1.0
	open_button.offset_left = -150
	open_button.offset_right = -18
	open_button.offset_top = 78
	open_button.offset_bottom = 122
	open_button.pressed.connect(_toggle_inventory)

func _refresh_inventory_panel() -> void:
	if is_instance_valid(backpack):
		backpack.refresh()

func _select_slot(index: int) -> void:
	if is_instance_valid(backpack):
		backpack.select(index)

func _toggle_inventory() -> void:
	if paused or survival_dead or not is_instance_valid(backpack) or leaving:
		return
	var open: bool = not backpack.is_open()
	backpack.set_open(open)
	if open:
		var joystick := get_tree().get_first_node_in_group("touch_joystick")
		if is_instance_valid(joystick):
			joystick.call("_reset")
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif not mobile_controls:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	player.set_physics_process(not open)
	player.set_process_input(not open)
	player.set_process_unhandled_input(not open)

func consume(item: String) -> void:
	if backpack.count(item) <= 0:
		return
	backpack.add(item, -1)
	var animation := "eat"
	match item:
		"bandage":
			health = minf(100.0, health + 35.0)
			_set_health(health)
			animation = "heal"
		"boiled_water":
			hydration = minf(100.0, hydration + 30.0)
		"cooked_fish":
			hunger = minf(100.0, hunger + 40.0)
		"cooked_meat":
			hunger = minf(100.0, hunger + 35.0)
		_:
			hunger = minf(100.0, hunger + 10.0)
			if randf() < 0.5:
				_damage(10.0, "Food poisoning")
	_update_survival()
	if backpack.is_open():
		_toggle_inventory()
	body_model.play(animation)

# Supply crates: each can be opened once.
func _build_loot(chapter: int) -> void:
	var list: Array = []
	match chapter:
		1:
			list = [
				[Vector3(-7.0, 0, -3.5), {"bandage": 1, "scrap": 2}], [Vector3(15.0, 0, -31.0), {"scrap": 2, "cloth": 1}],
				[Vector3(-15.0, 0, -49.0), {"cloth": 2, "stone": 1}], [Vector3(-7.0, 0, 33.0), {"scrap": 2, "cloth": 2}],
				[Vector3(15.0, 0, -97.0), {"scrap": 2, "bandage": 1}], [Vector3(-15.0, 0, -151.0), {"scrap": 3, "cloth": 2}]]
		2:
			list = [
				[Vector3(253.0, 0, -171.0), {"hide": 3, "bandage": 2, "cloth": 2}], [Vector3(-262.0, 0, -116.0), {"scrap": 5, "cloth": 1}],
				[Vector3(241.0, 0, -484.0), {"stone": 4, "scrap": 2}], [Vector3(7.0, 0, 4.0), {"stone": 1, "scrap": 1}],
				[Vector3(-16.0, 0, -300.0), {"bandage": 1, "cloth": 2}]]
		3:
			list = [[Vector3(2.0, 0, -12.0), {"bandage": 2, "cloth": 2}], [Vector3(-13.0, 9.0, -150.0), {"scrap": 3, "hide": 2}], [Vector3(8.0, 19.0, -272.0), {"bandage": 2, "scrap": 2}]]
		4:
			list = [[Vector3(4.0, 0, 51.0), {"bandage": 3, "pickaxe": 1, "sword": 1, "bow": 1, "arrow": 20}], [Vector3(-36.0, 0, 10.0), {"bandage": 1}]]
	var flags: Dictionary = SaveManager.current_save.get("world_flags", {})
	for i in range(list.size()):
		var key := "loot_%d_%d" % [chapter, i]
		var pos: Vector3 = list[i][0]
		if wilds != null:
			pos.y = wilds.height_at(pos.x, pos.z)
		_make_crate(key, pos, list[i][1], bool(flags.get(key, false)))

func _make_crate(key: String, pos: Vector3, contents: Dictionary, opened: bool) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_to_group("action")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.8, 0.75)
	shape.shape = box
	shape.position.y = 0.4
	body.add_child(shape)
	var paint := _material(Color(0.13, 0.2, 0.15), 0.4, 0.6)
	var metal := _material(Color(0.2, 0.22, 0.23), 0.6, 0.5)
	_add_box(body, "Base", Vector3(1.0, 0.55, 0.75), Vector3(0, 0.28, 0), paint)
	for x in [-0.38, 0.38]:
		_add_box(body, "Band", Vector3(0.09, 0.57, 0.78), Vector3(x, 0.28, 0), metal)
	var hinge := Node3D.new()
	hinge.position = Vector3(0, 0.56, -0.37)
	body.add_child(hinge)
	_add_box(hinge, "Lid", Vector3(1.04, 0.16, 0.78), Vector3(0, 0.07, 0.39), paint)
	_add_box(hinge, "Latch", Vector3(0.16, 0.14, 0.05), Vector3(0, 0.03, 0.8), metal)
	var label := Label3D.new()
	label.text = "EMPTY" if opened else "SUPPLIES [USE]"
	label.font_size = 28
	label.pixel_size = 0.004
	label.position.y = 1.05
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(label)
	if opened:
		hinge.rotation.x = -1.8
	add_child(body)
	body.set_meta("action", func() -> void:
		if bool(SaveManager.current_save.get("world_flags", {}).get(key, false)):
			_set_status_message("ALREADY SEARCHED")
			return
		SaveManager.set_world_flag(key, true)
		var found: PackedStringArray = []
		for id in contents:
			backpack.add(id, int(contents[id]))
			found.append("+%d %s" % [int(contents[id]), ITEMS.title(id).to_upper()])
		create_tween().tween_property(hinge, "rotation:x", -1.8, 0.5).set_trans(Tween.TRANS_BACK)
		label.text = "EMPTY"
		_set_status_message("  ".join(found)))

# Chapter 02 survival: gather food from bushes and water from springs. Both regrow.
func _build_survival_supplies() -> void:
	var flags: Dictionary = SaveManager.current_save.get("world_flags", {})
	hunger = float(flags.get("hunger", 100.0))
	hydration = float(flags.get("hydration", 100.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1207
	for i in range(100):
		var x := rng.randf_range(-370.0, 370.0)
		var z := rng.randf_range(-610.0, 10.0)
		# The first few are always close to the start and the main trail.
		if i < 24:
			x = (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(6.0, 16.0) + (10.0 if i > 6 else 0.0)
			z = -14.0 - i * 17.0
		var ground: float = wilds.height_at(x, z)
		if ground < -0.7:
			continue
		if i % 5 == 0:
			_make_resource("water", "SPRING", Vector3(x, ground + 0.15, z), Vector3(2.0, 0.3, 2.0), Color(0.08, 0.22, 0.28), 5, 30.0)
		elif i % 5 < 3:
			_make_resource("food", "BERRY BUSH", Vector3(x, ground + 0.5, z), Vector3(1.1, 1.0, 1.1), Color(0.16, 0.09, 0.12), 3, 60.0)
		else:
			_make_resource("timber", "DEAD TREE - CHOP", Vector3(x, ground + 1.2, z), Vector3(0.9, 2.4, 0.9), Color(0.28, 0.17, 0.08), 3, 90.0)
	for i in range(90):
		var x := rng.randf_range(-370.0, 370.0)
		var z := rng.randf_range(-610.0, 10.0)
		if i < 12:
			x = (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(4.0, 11.0) + (8.0 if i > 5 else 0.0)
			z = -8.0 - i * 13.0
		var ground: float = wilds.height_at(x, z)
		if ground < -0.7:
			continue
		if i % 2 == 0:
			_make_resource("pebbles", "LOOSE STONES", Vector3(x, ground + 0.15, z), Vector3(0.8, 0.35, 0.8), Color(0.35, 0.36, 0.34), 2, 120.0)
		else:
			_make_resource("stone", "ORE ROCK - PICKAXE", Vector3(x, ground + 0.5, z), Vector3(1.5, 1.2, 1.5), Color(0.3, 0.27, 0.25), 3, 150.0)
	var shore := Vector3(-178.0, 0.0, -440.0)
	shore.y = wilds.height_at(shore.x, shore.z) + 0.15
	var lake := _make_resource("pond", "LAKE - DRINK OR FISH", shore, Vector3(3.6, 0.3, 3.6), Color(0.05, 0.16, 0.24), 999, 1.0)
	lake.add_to_group("pond")

func _fell_tree(tree: Node3D) -> void:
	var home := tree.position
	var shape := tree.get_child(0) as CollisionShape3D
	shape.set_deferred("disabled", true)
	var inward := -signf(home.x)
	var fall := create_tween()
	fall.tween_property(tree, "rotation:z", -inward * PI * 0.5, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		tree.visible = false
		for i in range(3):
			var wood_log: RigidBody3D = PROPS.spawn(self, Vector3(home.x + inward * (0.8 + i * 0.8), home.y + 0.6, home.z), true, Color(0.28, 0.17, 0.08))
			wood_log.rotation.x = PI * 0.5
			wood_log.scale = Vector3.ONE
			wood_log.add_to_group("log")
	)
	get_tree().create_timer(float(tree.get_meta("regrow")), false).timeout.connect(func() -> void:
		if is_instance_valid(tree):
			tree.rotation.z = 0.0
			tree.visible = true
			shape.disabled = false
			tree.set_meta("uses", tree.get_meta("max_uses"))
	)

func _make_resource(kind: String, title: String, pos: Vector3, size: Vector3, color: Color, uses: int, regrow: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_to_group("resource_node")
	body.set_meta("kind", kind)
	body.set_meta("uses", uses)
	body.set_meta("max_uses", uses)
	body.set_meta("regrow", regrow)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	if kind == "stone" or kind == "pebbles":
		mesh.mesh = DECOR.rock(size * 0.75, int(absf(pos.x * 7.0 + pos.z)))
	elif kind == "food":
		var bush := SphereMesh.new()
		bush.radius = size.x * 0.5
		bush.height = size.y
		mesh.mesh = bush
	else:
		var shaped := CylinderMesh.new()
		shaped.top_radius = size.x * (0.5 if kind == "water" else 0.35)
		shaped.bottom_radius = size.x * 0.5
		shaped.height = size.y
		mesh.mesh = shaped
	mesh.material_override = _material(color, 0.0, 0.9, Color.BLACK, "bark" if kind == "timber" else ("rock" if kind in ["stone", "pebbles"] else "panel"))
	if kind == "food":
		mesh.free()
		var leaves := TEXTURES.leaf_cluster(110, 0.6, 0.34)
		body.add_child(leaves)
		var berry := SphereMesh.new()
		berry.radius = 0.045
		berry.height = 0.09
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.5, 0.03, 0.08)
		for i in range(14):
			var dot := MeshInstance3D.new()
			dot.mesh = berry
			dot.material_override = red
			var turn: float = i * 2.4
			var height: float = 1.0 - (i + 0.5) / 7.0
			dot.position = Vector3(cos(turn) * sqrt(1.0 - height * height), height, sin(turn) * sqrt(1.0 - height * height)) * 0.55
			body.add_child(dot)
	else:
		body.add_child(mesh)
	var label := Label3D.new()
	label.text = title
	label.font_size = 24
	label.pixel_size = 0.005
	label.position.y = size.y * 0.5 + 0.4
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(label)
	add_child(body)
	return body

func _gather(target: Node) -> void:
	if target.is_in_group("pond"):
		survival.use_pond()
		return
	var uses := int(target.get_meta("uses"))
	if uses <= 0:
		_set_status_message("EMPTY. COME BACK LATER")
		return
	var tool: String = backpack.held()
	var kind := str(target.get_meta("kind"))
	if kind == "stone" and not ITEMS.is_kind(tool, "pickaxe"):
		_set_status_message("TOO HARD. HOLD A PICKAXE")
		return
	uses = 0 if kind == "timber" and tool == "hatchet" else uses - 1
	var iron := tool == "pickaxe"
	target.set_meta("uses", uses)
	match kind:
		"food":
			var meal := 14.0 if tool == "knife" else (11.0 if tool == "stone_knife" else 8.0)
			hunger = minf(100.0, hunger + meal)
			_update_survival()
			body_model.play("eat")
			_set_status_message("ATE BERRIES  +%d FOOD" % int(meal))
		"water":
			survival.drink_dirty()
		"timber":
			_punch_tree((target as Node3D).global_position + Vector3(0, 0.3, 0))
			if uses == 0:
				_set_status_message("TIMBER! PICK UP THE LOGS")
				_fell_tree(target as Node3D)
				return
		"pebbles":
			backpack.add("stone", 1)
			_set_status_message("PICKED UP STONE  +1")
		"stone":
			backpack.add("stone", 1)
			var lucky := uses == 0 or randf() < (0.55 if iron else 0.25)
			if lucky:
				backpack.add("scrap", 1)
			_set_status_message("+1 STONE  +1 SCRAP" if lucky else "+1 STONE")
	if uses == 0:
		var node := target as Node3D
		node.scale = Vector3(1.0, 0.35, 1.0)
		var timer := get_tree().create_timer(float(target.get_meta("regrow")), false)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(node):
				node.set_meta("uses", node.get_meta("max_uses"))
				node.scale = Vector3.ONE
		)

func _update_survival() -> void:
	SaveManager.set_world_flag("hunger", hunger)
	SaveManager.set_world_flag("hydration", hydration)
	if is_instance_valid(survival_label):
		survival_label.text = "FOOD %d%%  |  WATER %d%%" % [int(hunger), int(hydration)]

# Chapter 02 construction: collect timber, then place simple shelter pieces.
func _build_construction_hud(layer: CanvasLayer) -> void:
	var open := Button.new()
	open.text = "BUILD"
	open.anchor_left = 1.0
	open.anchor_right = 1.0
	open.offset_left = -150
	open.offset_right = -18
	open.offset_top = 132
	open.offset_bottom = 176
	layer.add_child(open)
	open.add_to_group("touch_ui")
	open.pressed.connect(_toggle_building)
	building_panel = PanelContainer.new()
	layer.add_child(building_panel)
	building_panel.anchor_left = 0.5
	building_panel.anchor_right = 0.5
	building_panel.anchor_top = 0.5
	building_panel.anchor_bottom = 0.5
	building_panel.offset_left = -170
	building_panel.offset_right = 170
	building_panel.offset_top = -150
	building_panel.offset_bottom = 150
	building_panel.add_to_group("touch_ui")
	building_panel.hide()
	_populate_building()

func _toggle_building() -> void:
	if paused or not is_instance_valid(building_panel):
		return
	building_panel.visible = not building_panel.visible
	if building_panel.visible:
		_populate_building()
		var joystick := get_tree().get_first_node_in_group("touch_joystick")
		if is_instance_valid(joystick): joystick.call("_reset")
		player.set_physics_process(false)
		player.set_process_input(false)
		player.set_process_unhandled_input(false)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		player.set_physics_process(true)
		player.set_process_input(true)
		player.set_process_unhandled_input(true)
		if not mobile_controls: Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _populate_building() -> void:
	for child in building_panel.get_children():
		child.queue_free()
	var stack := VBoxContainer.new()
	building_panel.add_child(stack)
	var heading := Label.new()
	heading.text = "BUILD  |  Timber: %d" % int(SaveManager.current_save.get("inventory", {}).get("timber", 0))
	stack.add_child(heading)
	for piece in ["Wall", "Floor", "Camp shelter", "Campfire", "Trap"]:
		var button := Button.new()
		button.text = "%s (%d timber)" % [piece, _piece_cost(piece)]
		button.pressed.connect(_place_structure.bind(piece))
		stack.add_child(button)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(_toggle_building)
	stack.add_child(close)

func _piece_cost(piece: String) -> int:
	var saving := 1 if is_instance_valid(backpack) and backpack.held() == "hammer" else 0
	return (6 if piece == "Camp shelter" else (4 if piece == "Campfire" else 3)) - saving

func _place_structure(piece: String) -> void:
	var cost := _piece_cost(piece)
	var inv: Dictionary = SaveManager.current_save.get("inventory", {})
	if int(inv.get("timber", 0)) < cost:
		_set_status_message("NOT ENOUGH TIMBER")
		return
	var camera := player.get_node_or_null("Camera3D") as Camera3D
	if camera == null: return
	var forward := -camera.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var pos := player.global_position + forward * 4.0
	pos.y = 0.0
	# Keep construction inside the outdoor play area and away from its boundary.
	if absf(pos.x) > 390.0 or pos.z > 8.0 or pos.z < -620.0 or wilds.height_at(pos.x, pos.z) < -0.8:
		_set_status_message("CANNOT BUILD HERE")
		return
	var angle := snappedf(atan2(forward.x, forward.z), PI / 2.0)
	var record := {"piece": piece, "x": pos.x, "z": pos.z, "angle": angle}
	_spawn_structure(record)
	placed_structures.append(record)
	SaveManager.set_world_flag("placed_structures", placed_structures)
	SaveManager.set_inventory_item("timber", int(inv.get("timber", 0)) - cost)
	_toggle_building()
	_set_status_message("STRUCTURE PLACED")

func _restore_structures() -> void:
	placed_structures = SaveManager.current_save.get("world_flags", {}).get("placed_structures", []).duplicate(true)
	for record in placed_structures:
		_spawn_structure(record)

func _spawn_structure(record: Dictionary) -> void:
	var root := Node3D.new()
	var x := float(record.get("x", 0))
	var z := float(record.get("z", 0))
	root.position = Vector3(x, wilds.height_at(x, z), z)
	root.rotation.y = float(record.get("angle", 0))
	add_child(root)
	var wood := _material(Color(0.28, 0.17, 0.08), 0.0, 0.9)
	var piece := str(record.get("piece", "Wall"))
	if piece == "Floor":
		_add_box(root, "TimberFloor", Vector3(3, 0.16, 3), Vector3(0, 0.04, 0), wood, true)
	elif piece == "Campfire":
		survival.make_campfire(root)
	elif piece == "Trap":
		survival.make_trap(root)
	elif piece == "Wall":
		_add_box(root, "TimberWall", Vector3(3, 2.5, 0.22), Vector3(0, 1.25, 0), wood, true)
	else:
		_add_box(root, "ShelterFloor", Vector3(3, 0.16, 3), Vector3(0, 0.04, 0), wood, true)
		_add_box(root, "ShelterBack", Vector3(3, 2.5, 0.22), Vector3(0, 1.25, 1.4), wood, true)
		_add_box(root, "ShelterLeft", Vector3(0.22, 2.5, 3), Vector3(-1.4, 1.25, 0), wood, true)
		_add_box(root, "ShelterRight", Vector3(0.22, 2.5, 3), Vector3(1.4, 1.25, 0), wood, true)
		_add_box(root, "ShelterRoof", Vector3(3.2, 0.2, 3.2), Vector3(0, 2.6, 0), wood, true)
		survival.make_bed(root)

# Depletion is timed continuously, independently of the slower meter tick.
func _update_exhaustion(delta: float) -> void:
	if survival_dead or not is_instance_valid(player):
		return
	var depleted := hunger <= 0.0 or hydration <= 0.0
	if depleted:
		exhaustion_seconds += delta
		player.set("survival_distress", 1.0)
		if exhaustion_seconds >= 10.0:
			_survival_death()
	else:
		exhaustion_seconds = 0.0
		player.set("survival_distress", 0.0)

func _survival_death() -> void:
	if survival_dead: return
	survival_dead = true
	paused = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.008, 0.008, 0.95)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var stack := VBoxContainer.new()
	center.add_child(stack)
	var title := Label.new()
	title.text = "GAME OVER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	stack.add_child(title)
	var reason := Label.new()
	reason.text = death_reason if health <= 0.0 else ("Dehydration" if hydration <= 0.0 else "Starvation")
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(reason)
	var retry := Button.new()
	if DIFFICULTY.mode() == "hardcore":
		SaveManager.delete_save()
		title.text = "YOU DIED"
		reason.text += "\nHardcore: one life. Your save is gone."
		retry.text = "Main menu"
		retry.pressed.connect(func() -> void:
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	else:
		retry.text = "Retry chapter"
		retry.pressed.connect(_retry_survival)
	stack.add_child(retry)

func _retry_survival() -> void:
	SaveManager.set_world_flag("hunger", 100.0)
	SaveManager.set_world_flag("hydration", 100.0)
	SaveManager.save_player_position(Vector3.ZERO)
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_fall_damage(amount: float) -> void:
	_damage(amount, "Fall damage")
	_set_status_message("FALL DAMAGE  -%d HP" % int(amount))

func _damage(amount: float, reason_text: String) -> void:
	if survival_dead: return
	if amount > 0.0:
		if is_instance_valid(backpack):
			var soak: float = backpack.armor()
			if reason_text == "Fall damage" and backpack.worn_in("feet") != "":
				soak += 0.3
			amount *= (1.0 - soak) * DIFFICULTY.value("damage")
		if is_instance_valid(body_model):
			body_model.play("hurt")
	health = maxf(0.0, health - amount)
	_set_health(health)
	if health <= 0.0 and not revived and backpack.full_set("red") and DIFFICULTY.mode() != "hardcore":
		revived = true
		_set_health(50.0)
		_set_status_message("THE ORISHANITE REFUSES TO LET YOU DIE")
		return
	if health <= 0.0:
		death_reason = reason_text
		_survival_death()
