extends Node3D
# Visible first-person body: torso and legs under the camera, hands in view.

var player: CharacterBody3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var walk := 0.0
var swing := 0.0
var bob_was_low := false
var was_on_floor := true
var thud: AudioStreamPlayer

func _ready() -> void:
	player = get_parent() as CharacterBody3D
	var coat := _mat(Color(0.55, 0.57, 0.56))
	var trousers := _mat(Color(0.08, 0.1, 0.14))
	var skin := _mat(Color(0.55, 0.36, 0.24))
	var boots := _mat(Color(0.04, 0.03, 0.025))
	_part(self, Vector3(0.46, 0.55, 0.22), Vector3(0, 1.08, 0.16), coat)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(float(side) * 0.13, 0.85, 0.12)
		add_child(hip)
		_part(hip, Vector3(0.18, 0.78, 0.2), Vector3(0, -0.4, 0), trousers)
		_part(hip, Vector3(0.2, 0.12, 0.34), Vector3(0, -0.8, -0.07), boots)
		legs.append(hip)
		var arm := Node3D.new()
		arm.position = Vector3(float(side) * 0.34, -0.38, -0.3)
		player.get_node("Camera3D").add_child(arm)
		_part(arm, Vector3(0.11, 0.11, 0.38), Vector3(0, 0, -0.08), coat)
		_part(arm, Vector3(0.1, 0.09, 0.14), Vector3(0, 0, -0.33), skin)
		arms.append(arm)
	thud = AudioStreamPlayer.new()
	thud.stream = _thud_sound()
	add_child(thud)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material

func _part(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)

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
	var step := sin(walk) * minf(speed / 4.0, 1.0)
	legs[0].rotation.x = step * 0.55
	legs[1].rotation.x = -step * 0.55
	swing = maxf(0.0, swing - delta * 3.0)
	for i in range(2):
		arms[i].rotation.x = sin(swing * PI) * 0.9 if i == 1 else 0.0
		arms[i].position.z = -0.3 + step * (0.04 if i == 0 else -0.04)
	var camera := player.get_node("Camera3D") as Camera3D
	camera.v_offset = absf(sin(walk)) * 0.045 * minf(speed / 4.0, 1.0)
	if grounded and not was_on_floor:
		thud.play()
	was_on_floor = grounded
