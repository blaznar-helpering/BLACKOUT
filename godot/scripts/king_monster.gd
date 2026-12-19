extends Node3D

var body: MeshInstance3D
var head: Node3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var eye_lights: Array[OmniLight3D] = []
var elapsed := 0.0

func _ready() -> void:
	_build()

func _material(color: Color, metallic := 0.0, roughness := 0.8, glow := Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if glow != Color.BLACK:
		m.emission_enabled = true
		m.emission = glow
		m.emission_energy_multiplier = 1.8
	return m

func _capsule(parent: Node3D, label: String, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = mat
	parent.add_child(mesh_node)
	return mesh_node

func _build() -> void:
	var hide := _material(Color(0.012, 0.016, 0.018), 0.12, 0.94)
	var bone := _material(Color(0.09, 0.105, 0.10), 0.05, 0.88)
	var crown_mat := _material(Color(0.11, 0.075, 0.035), 0.82, 0.28)
	var eye_mat := _material(Color(0.8, 0.015, 0.008), 0.1, 0.2, Color(1.0, 0.008, 0.002))
	_capsule(self, "KingTorso", 0.62, 2.05, Vector3(0, 2.45, 0), hide)
	_capsule(self, "KingNeck", 0.26, 0.65, Vector3(0, 3.55, -0.02), bone)
	head = Node3D.new()
	head.name = "KingHead"
	head.position = Vector3(0, 3.92, -0.02)
	add_child(head)
	var skull := SphereMesh.new()
	skull.radius = 0.43
	skull.height = 0.86
	var skull_node := MeshInstance3D.new()
	skull_node.mesh = skull
	skull_node.material_override = hide
	head.add_child(skull_node)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.075
		eye_mesh.height = 0.15
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.19, 0.035, -0.39)
		eye.material_override = eye_mat
		head.add_child(eye)
		var glow := OmniLight3D.new()
		glow.position = eye.position
		glow.light_color = Color(1.0, 0.015, 0.005)
		glow.light_energy = 0.42
		glow.omni_range = 2.2
		glow.shadow_enabled = false
		head.add_child(glow)
		eye_lights.append(glow)
	# Three uneven crown prongs make the silhouette recognizable at a distance.
	for i in range(3):
		var spike := _capsule(head, "CrownProng_%d" % i, 0.075, 0.62 if i == 1 else 0.44, Vector3((i - 1) * 0.23, 0.58 if i == 1 else 0.49, 0), crown_mat)
		spike.rotation.z = deg_to_rad(float(i - 1) * -16.0)
	var crown_band := _capsule(head, "CrownBand", 0.48, 0.13, Vector3(0, 0.43, 0), crown_mat)
	crown_band.scale = Vector3(1.0, 0.5, 0.78)
	left_arm = _capsule(self, "LeftLongArm", 0.22, 2.45, Vector3(-0.82, 2.25, -0.03), hide)
	left_arm.rotation.z = deg_to_rad(-17.0)
	right_arm = _capsule(self, "RightLongArm", 0.22, 2.55, Vector3(0.82, 2.2, 0.02), hide)
	right_arm.rotation.z = deg_to_rad(17.0)
	_capsule(self, "LeftLeg", 0.28, 1.75, Vector3(-0.34, 0.82, 0), hide)
	_capsule(self, "RightLeg", 0.28, 1.75, Vector3(0.34, 0.82, 0), hide)
	# Long claw-like fingers, kept as simple tapered silhouettes.
	for side in [-1.0, 1.0]:
		for finger in range(3):
			var claw := _capsule(self, "Claw_%s_%d" % [str(side), finger], 0.055, 0.52, Vector3(side * (0.9 + finger * 0.08), 0.78, -0.02), bone)
			claw.rotation.z = deg_to_rad(side * (12.0 + finger * 9.0))

func _process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(head):
		head.rotation.y = sin(elapsed * 0.42) * 0.13
		head.rotation.x = sin(elapsed * 0.31) * 0.045
	if is_instance_valid(left_arm):
		left_arm.rotation.z = deg_to_rad(-17.0) + sin(elapsed * 0.55) * 0.045
	if is_instance_valid(right_arm):
		right_arm.rotation.z = deg_to_rad(17.0) - sin(elapsed * 0.48) * 0.04
	for light in eye_lights:
		light.light_energy = 0.34 + (sin(elapsed * 1.7) + 1.0) * 0.12
