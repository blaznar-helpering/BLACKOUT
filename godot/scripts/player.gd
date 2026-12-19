extends CharacterBody3D

@export var walk_speed := 4.2
@export var gravity := 18.0
@onready var camera: Camera3D = $Camera3D
var look_sensitivity := 1.0
var pitch := 0.0
var jump_requested := false
var look_touch_id := -1
@export var jump_speed := 5.5

func _ready() -> void:
	_ensure_input_actions()
	_add_key_action("jump", KEY_SPACE)
	look_sensitivity = float(SaveManager.get_setting("look_sensitivity", 1.0))
	camera.fov = float(SaveManager.get_setting("fov", 78.0))
	var preset := SaveManager.get_graphics_preset()
	var default_distance := 35.0 if preset == "Battery Saver" else (150.0 if preset == "Ultra" else (90.0 if preset == "High" else 55.0))
	camera.far = float(SaveManager.get_setting("render_distance", default_distance))
	if not _is_mobile_device():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _is_mobile_device() -> bool:
	var platform := OS.get_name().to_lower()
	var display := DisplayServer.get_name().to_lower()
	return platform == "android" or platform == "ios" or display == "android" or display == "ios" or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()

func _ensure_input_actions() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_forward", KEY_UP)
	_add_key_action("move_back", KEY_DOWN)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_RIGHT)

func _add_key_action(action_name: String, key_code: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key_code
	if not InputMap.action_get_events(action_name).any(func(existing: InputEvent) -> bool:
		return existing is InputEventKey and existing.physical_keycode == key_code
	):
		InputMap.action_add_event(action_name, event)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and look_touch_id == -1:
			var viewport_rect := get_viewport().get_visible_rect()
			var right_edge := viewport_rect.position.x + viewport_rect.size.x
			var midpoint := viewport_rect.position.x + viewport_rect.size.x * 0.5
			# UI buttons must never be mistaken for camera-look gestures.
			if event.position.x >= midpoint and event.position.x <= right_edge and not _touch_is_over_ui(event.position):
				look_touch_id = event.index
		elif not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		var invert := -1.0 if bool(SaveManager.get_setting("invert_look", false)) else 1.0
		rotate_y(-event.relative.x * 0.004 * look_sensitivity)
		pitch = clampf(pitch - event.relative.y * 0.004 * look_sensitivity * invert, -1.45, 1.45)
		camera.rotation.x = pitch

func _touch_is_over_ui(screen_position: Vector2) -> bool:
	for node in get_tree().get_nodes_in_group("touch_ui"):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var local_position := control.get_global_transform_with_canvas().affine_inverse() * screen_position
		if Rect2(Vector2.ZERO, control.size).has_point(local_position):
			return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var invert := -1.0 if bool(SaveManager.get_setting("invert_look", false)) else 1.0
		rotate_y(-event.relative.x * 0.0025 * look_sensitivity)
		pitch = clampf(pitch - event.relative.y * 0.0025 * look_sensitivity * invert, -1.45, 1.45)
		camera.rotation.x = pitch
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
		if Input.is_action_just_pressed("jump") or jump_requested:
			velocity.y = jump_speed
	jump_requested = false
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joystick := get_tree().get_first_node_in_group("touch_joystick")
	if is_instance_valid(joystick):
		var touch_vector: Vector2 = joystick.get("stick")
		if touch_vector.length() > input_vector.length():
			input_vector = touch_vector
	var direction := global_transform.basis * Vector3(input_vector.x, 0, input_vector.y)
	if direction.length() > 0.01:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
	move_and_slide()
