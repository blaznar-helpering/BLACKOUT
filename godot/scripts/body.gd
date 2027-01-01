extends Node3D
# First-person body: lab coat, belt, jointed legs, boots, sleeves and hands with fingers.

const HAND_L := preload("res://assets/hands/Hand_Nails_low_L.gltf")
const HAND_R := preload("res://assets/hands/Hand_Nails_low_R.gltf")

var player: CharacterBody3D
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var arms: Array[Node3D] = []
var walk := 0.0
var swing := 0.0
var was_on_floor := true
var thud: AudioStreamPlayer
var footstep: AudioStreamPlayer
var last_stride := 0

func _ready() -> void:
	player = get_parent() as CharacterBody3D
	var coat := _mat(Color(0.62, 0.64, 0.63), 0.85)
	var shirt := _mat(Color(0.12, 0.2, 0.24), 0.9)
	var trousers := _mat(Color(0.07, 0.08, 0.11), 0.95)
	var leather := _mat(Color(0.09, 0.055, 0.035), 0.55)
	var sole := _mat(Color(0.015, 0.015, 0.015), 1.0)
	var skin := _mat(Color(0.56, 0.37, 0.25), 0.7)
	var metal := _mat(Color(0.5, 0.45, 0.3), 0.3)
	var hand_skin := _mat(Color(0.72, 0.68, 0.66), 0.8)
	hand_skin.albedo_texture = preload("res://assets/hands/skin.png")
	hand_skin.normal_enabled = true
	hand_skin.normal_texture = preload("res://assets/hands/hands_normal.png")
	# Torso sits behind the eyes so looking down shows the coat and legs, not a slab.
	_capsule(self, 0.13, 0.55, Vector3(-0.07, 1.04, 0.3), coat)
	_capsule(self, 0.13, 0.55, Vector3(0.07, 1.04, 0.3), coat)
	_box(self, Vector3(0.07, 0.42, 0.04), Vector3(0, 1.06, 0.17), shirt)
	_box(self, Vector3(0.3, 0.05, 0.18), Vector3(0, 0.85, 0.22), leather)
	_box(self, Vector3(0.06, 0.045, 0.02), Vector3(0, 0.85, 0.125), metal)
	for i in range(3):
		_ball(self, 0.012, Vector3(-0.05, 0.96 + i * 0.1, 0.155), metal)
	for value in [-1.0, 1.0]:
		var side: float = value
		_box(self, Vector3(0.12, 0.32, 0.03), Vector3(side * 0.14, 0.72, 0.3), coat)
		var hip := _joint(self, Vector3(side * 0.11, 0.83, 0.16))
		_capsule(hip, 0.082, 0.46, Vector3(0, -0.2, 0), trousers)
		var knee := _joint(hip, Vector3(0, -0.4, 0))
		_capsule(knee, 0.066, 0.44, Vector3(0, -0.19, 0), trousers)
		_capsule(knee, 0.074, 0.18, Vector3(0, -0.33, 0), leather)
		var toe := _capsule(knee, 0.062, 0.24, Vector3(0, -0.37, -0.06), leather)
		toe.rotation.x = PI * 0.5
		_box(knee, Vector3(0.13, 0.03, 0.27), Vector3(0, -0.42, -0.05), sole)
		hips.append(hip)
		knees.append(knee)
		var arm := _joint(player.get_node("Camera3D") as Node3D, Vector3(side * 0.31, -0.33, -0.44))
		arm.rotation = Vector3(0.3, side * 0.24, 0.0)
		_tube(arm, 0.036, 0.062, 0.36, Vector3(0, 0, 0.2), coat)
		_tube(arm, 0.035, 0.038, 0.035, Vector3(0, 0, 0.012), shirt)
		var hand: Node3D = (HAND_L if side < 0.0 else HAND_R).instantiate()
		# The model's fingers point forward; roll it so the palm faces down and inward.
		hand.rotation.z = side * deg_to_rad(72.0)
		hand.position = Vector3(0, 0, 0.0)
		arm.add_child(hand)
		_apply_skin(hand, hand_skin)
		arms.append(arm)
	thud = AudioStreamPlayer.new()
	thud.stream = _thud_sound()
	add_child(thud)
	footstep = AudioStreamPlayer.new()
	footstep.stream = preload("res://scripts/sound.gd").step()
	footstep.volume_db = -6.0
	add_child(footstep)

func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	return material

func _apply_skin(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_apply_skin(child, material)

func _tube(parent: Node3D, front: float, back: float, length: float, pos: Vector3, material: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = back
	shape.bottom_radius = front
	shape.height = length
	var mesh := _mesh(parent, shape, pos, material)
	mesh.rotation.x = PI * 0.5

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node

func _mesh(parent: Node3D, shape: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent, shape, pos, material)

func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	return _mesh(parent, shape, pos, material)

func _ball(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	return _mesh(parent, shape, pos, material)

func _thud_sound() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(4410)
	for i in range(2205):
		var t := float(i) / 22050.0
		data.encode_s16(i * 2, int(sin(t * TAU * 70.0) * exp(-t * 40.0) * 24000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav

func swing_hands() -> void:
	swing = 1.0

func _physics_process(delta: float) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var grounded := player.is_on_floor()
	if grounded and speed > 0.4:
		walk += delta * speed * 2.0
	var amount := minf(speed / 4.0, 1.0)
	var stride := int(walk / PI)
	if stride != last_stride and grounded and speed > 0.4:
		last_stride = stride
		footstep.pitch_scale = randf_range(0.85, 1.15)
		footstep.play()
	var step := sin(walk) * amount
	swing = maxf(0.0, swing - delta * 3.0)
	for i in range(2):
		var direction := 1.0 if i == 0 else -1.0
		hips[i].rotation.x = step * 0.5 * direction
		knees[i].rotation.x = -maxf(0.0, cos(walk) * direction) * 0.7 * amount
		arms[i].position.z = -0.44 + step * 0.035 * direction
		arms[i].rotation.x = 0.3 + (sin(swing * PI) * 0.8 if i == 1 else 0.0)
	var camera := player.get_node("Camera3D") as Camera3D
	camera.v_offset = absf(sin(walk)) * 0.045 * amount
	if grounded and not was_on_floor:
		thud.play()
	was_on_floor = grounded
