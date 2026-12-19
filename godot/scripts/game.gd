extends Node3D

const SURFACE_SHADER := preload("res://shaders/facility_surface.gdshader")
const PLAYER_SCENE := preload("res://scenes/player.tscn")
var player: CharacterBody3D
var hud_label: Label
var pause_layer: Control
var paused := false
var autosave_elapsed := 0.0

func _ready() -> void:
	if SaveManager.current_save.is_empty():
		SaveManager.load_game()
	_build_environment()
	_build_corridor()
	_spawn_player()
	_build_hud()
	SaveManager.apply_frame_limit()
	if bool(SaveManager.current_save.get("world_flags", {}).get("play_intro", false)):
		_play_intro()

func _process(delta: float) -> void:
	if not paused:
		SaveManager.add_play_time(delta)
		autosave_elapsed += delta
		if autosave_elapsed >= 20.0:
			autosave_elapsed = 0.0
			if is_instance_valid(player):
				SaveManager.save_player_position(player.global_position)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.008, 0.014, 0.022)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.30, 0.42, 0.48)
	var brightness := float(SaveManager.get_setting("brightness", 1.0))
	environment.ambient_light_energy = 0.55 * brightness
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_energy = 0.18
	sun.shadow_enabled = SaveManager.get_graphics_preset() == "Ultra"
	add_child(sun)

func _material(color: Color, metallic := 0.0, roughness := 0.8, emission := Color.BLACK) -> Material:
	var material := ShaderMaterial.new()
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

func _build_corridor() -> void:
	var concrete := _material(Color(0.12, 0.16, 0.18), 0.18, 0.82)
	var dark_metal := _material(Color(0.035, 0.055, 0.065), 0.65, 0.42)
	var trim := _material(Color(0.12, 0.23, 0.25), 0.5, 0.38)
	var cyan := _material(Color(0.08, 0.65, 0.72), 0.25, 0.3, Color(0.02, 0.65, 0.75))
	_add_box(self, "Floor", Vector3(8, 0.3, 64), Vector3(0, -0.2, -28), concrete, true)
	_add_box(self, "Ceiling", Vector3(8, 0.3, 64), Vector3(0, 4.8, -28), dark_metal, true)
	_add_box(self, "LeftWall", Vector3(0.3, 5, 64), Vector3(-4, 2.3, -28), concrete, true)
	_add_box(self, "RightWall", Vector3(0.3, 5, 64), Vector3(4, 2.3, -28), concrete, true)
	for index in range(16):
		var z := -index * 4.0 - 2.0
		_add_box(self, "WallRibL_%02d" % index, Vector3(0.22, 4.8, 0.32), Vector3(-3.78, 2.25, z), trim)
		_add_box(self, "WallRibR_%02d" % index, Vector3(0.22, 4.8, 0.32), Vector3(3.78, 2.25, z), trim)
		_add_box(self, "CeilingPanel_%02d" % index, Vector3(2.2, 0.12, 1.5), Vector3(0, 4.58, z), dark_metal)
		_add_box(self, "LightStrip_%02d" % index, Vector3(0.08, 0.05, 1.8), Vector3(-3.58, 3.7, z), cyan)
		_add_box(self, "LightStripR_%02d" % index, Vector3(0.08, 0.05, 1.8), Vector3(3.58, 3.7, z), cyan)
	_add_box(self, "Bulkhead", Vector3(3.0, 3.8, 0.35), Vector3(0, 1.8, -58), dark_metal)
	_add_box(self, "BulkheadStatus", Vector3(2.3, 0.08, 0.08), Vector3(0, 3.2, -57.78), cyan)

	var preset := SaveManager.get_graphics_preset()
	var light_positions: Array[float] = [-8.0, -16.0, -24.0, -32.0, -40.0, -48.0]
	var light_count := 2 if preset == "Battery Saver" else (6 if preset == "Ultra" else (4 if preset == "High" else 3))
	var brightness := float(SaveManager.get_setting("brightness", 1.0))
	for index in range(light_count):
		var z: float = light_positions[index]
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.8, z)
		lamp.light_color = Color(0.12, 0.72, 0.78)
		lamp.light_energy = 0.65 * brightness
		lamp.omni_range = 8.0
		lamp.shadow_enabled = false
		add_child(lamp)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child(player)
	var data := SaveManager.load_game()
	if not data.is_empty():
		player.position = Vector3(
			float(data.get("position_x", 0.0)),
			float(data.get("position_y", 0.0)),
			float(data.get("position_z", 0.0))
		)
	else:
		player.position = Vector3(0, 0, 0)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.01, 0.025, 0.035, 0.78)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	hud_label = Label.new()
	hud_label.text = "CHAPTER 01  //  THE INCIDENT\nExplore the research facility.\nWASD / ARROWS: MOVE     ESC: PAUSE"
	hud_label.add_theme_color_override("font_color", Color(0.68, 0.9, 0.91))
	panel.add_child(hud_label)

	var joystick := preload("res://scripts/touch_joystick.gd").new()
	layer.add_child(joystick)
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 24
	joystick.offset_right = 180
	joystick.offset_top = -180
	joystick.offset_bottom = -24

	var pause_button := Button.new()
	pause_button.text = "Ⅱ"
	pause_button.custom_minimum_size = Vector2(58, 52)
	layer.add_child(pause_button)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -76
	pause_button.offset_right = -18
	pause_button.offset_top = 18
	pause_button.offset_bottom = 70
	pause_button.pressed.connect(_open_pause_menu)

func _unhandled_input(event: InputEvent) -> void:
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

func _play_intro() -> void:
	player.set_physics_process(false)
	player.set_process_input(false)
	player.set_process_unhandled_input(false)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var overlay := ColorRect.new()
	overlay.color = Color(0.01, 0.02, 0.03, 1.0)
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caption := Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.add_theme_font_size_override("font_size", 28)
	caption.text = "BLACKOUT\\nTHE INCIDENT"
	var tween := create_tween()
	tween.tween_interval(1.8)
	tween.tween_callback(func() -> void: caption.text = "MIDNIGHT  //  A routine trip home")
	tween.tween_interval(2.2)
	tween.tween_callback(func() -> void: caption.text = "A sudden impact. Everything goes dark.")
	tween.tween_interval(2.2)
	tween.tween_callback(func() -> void: caption.text = "CHAPTER 01  //  THE INCIDENT")
	tween.tween_interval(1.6)
	tween.tween_property(overlay, "modulate:a", 0.0, 0.8)
	tween.tween_callback(func() -> void:
		layer.queue_free()
		player.set_physics_process(true)
		player.set_process_input(true)
		player.set_process_unhandled_input(true)
		SaveManager.set_world_flag("play_intro", false)
	)
