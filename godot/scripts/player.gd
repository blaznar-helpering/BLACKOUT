extends CharacterBody3D

signal fall_damaged(amount: float)
var fall_start_y := 0.0
var was_grounded := true
var fall_tracking := false

@export var walk_speed := 4.2
@export var gravity := 18.0
@export var jump_speed := 5.5

var camera: Camera3D
var look_sensitivity := 1.0
var pitch := 0.0
var jump_requested := false
var look_touch_id := -1
var is_mobile := false
var sprint_requested := false
var survival_distress := 0.0
var survival_time := 0.0
var stamina := 100.0
var max_stamina := 100.0
var sprint_speed := 7.2
var stamina_drain := 28.0
var stamina_regen := 19.0

func _ready() -> void:
	_ensure_input_actions()
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("sprint", KEY_SHIFT)
	_ensure_camera()

	var sm := get_node_or_null("/root/SaveManager")
	if is_instance_valid(sm):
		look_sensitivity = float(sm.get_setting("look_sensitivity", 1.0))
		var preset: String = str(sm.get_graphics_preset())
		var default_distance := 35.0 if preset == "Battery Saver" else (150.0 if preset == "Ultra" else (90.0 if preset == "High" else 55.0))
		camera.far = float(sm.get_setting("render_distance", default_distance))
		camera.fov = float(sm.get_setting("fov", 78.0))
	else:
		camera.far = 55.0
		camera.fov = 78.0

	is_mobile = _is_mobile_device()
	if not is_mobile:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _ensure_camera() -> void:
	# Reuse a camera even if another scene version nested it under a pivot.
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = find_child("Camera3D", true, false) as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.position = Vector3(0.0, 1.58, 0.0)
		add_child(camera)
	if camera.current == false:
		camera.current = true

func _is_mobile_device() -> bool:
	var platform := OS.get_name().to_lower()
	var display := DisplayServer.get_name().to_lower()
	return platform == "android" or platform == "ios" or display == "android" or display == "ios" or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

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
		# Always accept the matching release, even while paused, so IDs cannot get stuck.
		if not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
			return
		if get_tree().paused:
			return
		if event.pressed and is_mobile and look_touch_id == -1:
			var viewport_rect := get_viewport().get_visible_rect()
			var midpoint := viewport_rect.position.x + viewport_rect.size.x * 0.5
			var right_edge := viewport_rect.position.x + viewport_rect.size.x
			if event.position.x >= midpoint and event.position.x <= right_edge and not _touch_is_over_ui(event.position):
				look_touch_id = event.index
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		if get_tree().paused:
			return
		var sm := get_node_or_null("/root/SaveManager")
		var invert := -1.0 if is_instance_valid(sm) and bool(sm.get_setting("invert_look", false)) else 1.0
		rotate_y(-event.relative.x * 0.004 * look_sensitivity)
		pitch = clampf(pitch - event.relative.y * 0.004 * look_sensitivity * invert, -1.45, 1.45)
		if is_instance_valid(camera):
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
	if get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sm := get_node_or_null("/root/SaveManager")
		var invert := -1.0 if is_instance_valid(sm) and bool(sm.get_setting("invert_look", false)) else 1.0
		rotate_y(-event.relative.x * 0.0025 * look_sensitivity)
		pitch = clampf(pitch - event.relative.y * 0.0025 * look_sensitivity * invert, -1.45, 1.45)
		if is_instance_valid(camera):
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
	var wants_sprint := (Input.is_action_pressed("sprint") or sprint_requested) and input_vector.length() > 0.1 and stamina > 0.0
	var current_speed := sprint_speed if wants_sprint else walk_speed
	if survival_distress > 0.0:
		survival_time += delta
		current_speed *= lerpf(1.0, 0.35, survival_distress)
		if is_instance_valid(camera):
			camera.rotation.z = (PI + sin(survival_time * 5.0) * 0.12) * survival_distress
			camera.h_offset = sin(survival_time * 3.5) * 0.08 * survival_distress
	else:
		if is_instance_valid(camera):
			camera.rotation.z = 0.0
			camera.h_offset = 0.0
	if wants_sprint:
		stamina = maxf(0.0, stamina - stamina_drain * delta)
	else:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
	if direction.length() > 0.01:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0 * delta)
	var before_move_y := global_position.y
	var descending := velocity.y < 0.0
	move_and_slide()
	# Push loose crates, barrels and logs.
	for i in range(get_slide_collision_count()):
		var hit := get_slide_collision(i)
		var pushed := hit.get_collider() as RigidBody3D
		if pushed != null:
			pushed.apply_central_impulse(-hit.get_normal() * 1.2)
	if not is_on_floor():
		if not fall_tracking:
			fall_start_y = before_move_y
			fall_tracking = true
		fall_start_y = maxf(fall_start_y, global_position.y)
	elif fall_tracking:
		var distance := maxf(0.0, fall_start_y - global_position.y)
		fall_tracking = false
		if descending and distance > 3.0:
			fall_damaged.emit(minf(100.0, (distance - 3.0) * 12.0))
