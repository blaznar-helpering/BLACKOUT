extends Node3D
# Chapter 1's way out: a keycard blast door, an airlock, and daylight behind it.

const ATMOSPHERE := preload("res://scripts/atmosphere.gd")
const SOUND := preload("res://scripts/sound.gd")
const DOOR_Z := -164.0

var game: Node3D
var panels: Array = []
var lamp: OmniLight3D
var beacon: OmniLight3D
var status: Label3D
var daylight: OmniLight3D
var opening := false
var denied := 0.0
var clock := 0.0
var alarm: AudioStreamPlayer

func _mat(color: Color, metal := 0.3, glow := Color.BLACK) -> Material:
	return game._material(color, metal, 0.6, glow)

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, solid := false) -> Node3D:
	var node: Node3D
	if solid:
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		node = body
	else:
		node = Node3D.new()
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	mesh.material_override = material
	node.add_child(mesh)
	node.position = pos
	parent.add_child(node)
	return node

func _flat(color: Color, bright := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	if bright:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func setup(owner_game: Node3D) -> void:
	game = owner_game
	var steel := _mat(Color(0.18, 0.21, 0.23), 0.5)
	var dark := _mat(Color(0.05, 0.065, 0.075), 0.6)
	var wall := _mat(Color(0.12, 0.16, 0.18), 0.2)
	var yellow := _flat(Color(0.55, 0.43, 0.05))
	var black := _flat(Color(0.02, 0.02, 0.02))
	# Heavy frame.
	for side in [-1.0, 1.0]:
		_box(self, Vector3(1.4, 5.0, 1.4), Vector3(side * 3.4, 2.3, DOOR_Z), dark, true)
		for i in range(8):
			_box(self, Vector3(0.18, 0.3, 0.04), Vector3(side * 2.8, 0.3 + i * 0.6, DOOR_Z + 0.72), yellow)
	_box(self, Vector3(8.0, 1.1, 1.4), Vector3(0, 4.25, DOOR_Z), dark, true)
	# Two sliding leaves with ribs, bolts and hazard striping.
	for side in [-1.0, 1.0]:
		var leaf: Node3D = _box(self, Vector3(2.75, 3.75, 0.55), Vector3(side * 1.37, 1.85, DOOR_Z), steel, true)
		for i in range(4):
			_box(leaf, Vector3(2.4, 0.14, 0.12), Vector3(0, -1.45 + i * 0.95, 0.32), dark)
		for i in range(6):
			var stripe := _box(leaf, Vector3(0.22, 0.62, 0.03), Vector3(-1.1 + i * 0.44, -0.5, 0.3), yellow if i % 2 == 0 else black)
			stripe.rotation.z = -0.6
		_box(leaf, Vector3(0.18, 3.75, 0.62), Vector3(-side * 1.29, 0, 0), dark)
		for i in range(7):
			_box(leaf, Vector3(0.09, 0.09, 0.09), Vector3(side * 1.18, -1.6 + i * 0.53, 0.3), black)
		panels.append([leaf, side])
	# Card reader.
	_box(self, Vector3(0.45, 1.25, 0.35), Vector3(3.0, 0.62, DOOR_Z + 2.4), dark, true)
	_box(self, Vector3(0.36, 0.26, 0.06), Vector3(3.0, 1.34, DOOR_Z + 2.5), black)
	lamp = OmniLight3D.new()
	lamp.position = Vector3(3.0, 1.6, DOOR_Z + 2.8)
	lamp.light_color = Color(1.0, 0.15, 0.1)
	lamp.light_energy = 0.9
	lamp.omni_range = 3.5
	add_child(lamp)
	status = Label3D.new()
	status.text = "SURFACE ACCESS  -  LOCKED"
	status.font_size = 64
	status.pixel_size = 0.006
	status.position = Vector3(0, 4.25, DOOR_Z + 0.75)
	add_child(status)
	beacon = OmniLight3D.new()
	beacon.position = Vector3(0, 3.4, DOOR_Z + 2.0)
	beacon.light_color = Color(1.0, 0.2, 0.12)
	beacon.omni_range = 11.0
	beacon.light_energy = 0.3
	add_child(beacon)
	# Airlock beyond the door, ending in open daylight.
	_box(self, Vector3(8.0, 0.3, 16.0), Vector3(0, -0.2, -178.0), dark, true)
	_box(self, Vector3(8.0, 0.25, 16.0), Vector3(0, 4.75, -178.0), dark)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.3, 5.0, 16.0), Vector3(side * 4.0, 2.3, -178.0), wall, true)
		for i in range(4):
			_box(self, Vector3(0.25, 4.8, 0.35), Vector3(side * 3.75, 2.25, -171.0 - i * 4.0), dark)
	_box(self, Vector3(8.0, 5.0, 0.3), Vector3(0, 2.3, -186.2), _flat(Color(0.92, 0.94, 0.88), true), true)
	# Silhouettes of the forest against the light.
	for i in range(9):
		var x := -3.6 + i * 0.9
		var height := 1.4 + float((i * 7) % 5) * 0.35
		var trunk := _box(self, Vector3(0.12, height, 0.04), Vector3(x, height * 0.5, -186.0), _flat(Color(0.2, 0.28, 0.22), true))
		for tier in range(3):
			_box(trunk, Vector3(0.75 - tier * 0.2, 0.22, 0.04), Vector3(0, height * 0.15 + tier * 0.3, 0), _flat(Color(0.2, 0.28, 0.22), true))
	daylight = OmniLight3D.new()
	daylight.position = Vector3(0, 3.0, -182.0)
	daylight.light_color = Color(1.0, 0.94, 0.8)
	daylight.light_energy = 2.6
	daylight.omni_range = 22.0
	add_child(daylight)
	for i in range(5):
		ATMOSPHERE.beam(self, Vector3(-2.6 + i * 1.3, 4.4, -184.5), Vector3(0.05 * (i - 2), -0.34, 1.0), 19.0, 1.1, Color(1.0, 0.9, 0.62), 0.14)
	alarm = _build_alarm()
	add_child(alarm)
	_trigger(Vector3(0, 1.5, DOOR_Z + 4.5), Vector3(7.6, 3.0, 5.0), _on_approach)
	_trigger(Vector3(0, 1.5, -181.0), Vector3(7.6, 3.0, 4.0), _on_escape)

func _build_alarm() -> AudioStreamPlayer:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var grind := 0.0
	for i in range(rate * 3):
		var t := float(i) / rate
		grind = lerpf(grind, rng.randf_range(-1.0, 1.0), 0.05)
		var horn := sin(t * TAU * (440.0 if fmod(t, 0.8) < 0.4 else 330.0)) * 0.22
		data.encode_s16(i * 2, int(clampf((grind * 2.0 + horn) * (1.0 - t / 3.0), -1.0, 1.0) * 16000.0))
	var player := AudioStreamPlayer.new()
	player.stream = SOUND._wav(data, rate, false)
	return player

func _trigger(pos: Vector3, size: Vector3, action: Callable) -> void:
	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body == game.player:
			action.call())

func _on_approach() -> void:
	if opening:
		return
	if int(SaveManager.current_save.get("inventory", {}).get("security_keycard", 0)) <= 0:
		denied = 1.5
		game._set_status_message("ACCESS DENIED - SECURITY KEYCARD REQUIRED")
		return
	opening = true
	lamp.light_color = Color(0.2, 1.0, 0.45)
	status.text = "DOOR OPENING - STAND CLEAR"
	alarm.play()
	game.body_model.play("grab")
	game.body_model.shake = 0.5
	var tween := create_tween()
	tween.tween_interval(0.8)
	for entry in panels:
		var leaf: Node3D = entry[0]
		var side: float = entry[1]
		tween.parallel().tween_property(leaf, "position:x", side * 3.9, 2.4).set_delay(0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		status.text = "SURFACE ACCESS  -  OPEN"
		game._set_status_message("DAYLIGHT. GET OUT"))

func _on_escape() -> void:
	if not opening:
		return
	game.escape_facility()

func _process(delta: float) -> void:
	clock += delta
	denied = maxf(0.0, denied - delta)
	var flashing := opening or denied > 0.0
	beacon.light_energy = (0.6 + maxf(0.0, sin(clock * 9.0)) * 1.8) if flashing else 0.3
