extends Node3D
# What gives each stretch of the facility its own identity: bulkheads, signs,
# wreckage to walk around, and a different scene in the key rooms.

const FORM := preload("res://scripts/textures.gd")

var materials := {}

func _mat(color: Color, glow := 0.0, metal := 0.2) -> StandardMaterial3D:
	var key := "%s %.2f %.2f" % [color.to_html(), glow, metal]
	if not materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.65
		material.metallic = metal
		if glow > 0.0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = glow
		elif color.a >= 1.0:
			material.albedo_texture = FORM.surface("wall")
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * 0.5
		else:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materials[key] = material
	return materials[key]

func _box(size: Vector3, pos: Vector3, material: Material, solid := false, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = turn
	node.visibility_range_end = 65.0
	add_child(node)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		body.position = pos
		body.rotation = turn
		add_child(body)
	return node

func _tube(radius: float, height: float, pos: Vector3, material: Material, turn := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = turn
	node.visibility_range_end = 65.0
	add_child(node)

func _words(text: String, pos: Vector3, yaw: float, size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.004
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	label.rotation.y = yaw
	label.double_sided = false
	label.visibility_range_end = 45.0
	add_child(label)

func _ready() -> void:
	_corridor()
	_signs()
	_wreckage()
	_rooms()

func _corridor() -> void:
	var frame := _mat(Color(0.09, 0.095, 0.1), 0.0, 0.6)
	var yellow := _mat(Color(0.42, 0.31, 0.03))
	var black := _mat(Color(0.02, 0.02, 0.02))
	# Dark lower band and a rail down both walls, broken at the doors.
	var spans := [[36.0, 30.6], [27.4, 12.6], [9.4, -7.4], [-10.6, -25.4], [-28.6, -43.4], [-46.6, -65.4], [-68.6, -83.4], [-86.6, -101.4], [-104.6, -119.4], [-122.6, -137.4], [-140.6, -155.4], [-158.6, -162.0]]
	for span in spans:
		var middle: float = (float(span[0]) + float(span[1])) * 0.5
		var length: float = float(span[0]) - float(span[1])
		for side in [-1.0, 1.0]:
			_box(Vector3(0.05, 1.1, length), Vector3(side * 3.83, 0.55, middle), frame)
			_box(Vector3(0.1, 0.07, length), Vector3(side * 3.8, 1.14, middle), yellow)
	# Heavy bulkheads split the long corridor into sectors.
	var sector := 0
	for z in [20.0, 2.0, -18.0, -36.0, -56.0, -76.0, -94.0, -112.0, -130.0, -148.0]:
		for side in [-1.0, 1.0]:
			_box(Vector3(0.65, 4.6, 0.7), Vector3(side * 3.5, 2.25, z), frame, true)
			for k in range(6):
				_box(Vector3(0.1, 0.22, 0.72), Vector3(side * 3.16, 0.3 + k * 0.44, z), yellow if k % 2 == 0 else black)
		_box(Vector3(7.6, 0.75, 0.7), Vector3(0, 4.25, z), frame)
		var name: String = "SECTOR %s" % ["A", "B", "C", "D", "E", "F", "G", "H", "J", "K"][sector]
		_words(name + "   EXIT >>>" if sector < 9 else name + "   BLAST DOOR", Vector3(0, 4.15, z + 0.37), 0.0, 72, Color(0.75, 0.72, 0.6))
		sector += 1
	# Ceiling beams and a dim guide line on the floor.
	for i in range(33):
		var z := 32.0 - i * 6.0
		_box(Vector3(7.7, 0.22, 0.28), Vector3(0, 4.5, z), frame)
	for i in range(50):
		var z := 32.0 - i * 4.0
		_box(Vector3(0.09, 0.012, 1.6), Vector3(-0.9, -0.044, z), _mat(Color(0.1, 0.38, 0.22), 0.5))

func _signs() -> void:
	var names := {
		29.0: ["EQUIPMENT", "MAINTENANCE"], 11.0: ["INTAKE", "BRIEFING"],
		-9.0: ["SECURITY", "OBSERVATION"], -27.0: ["MEDICAL BAY", "LABORATORY"],
		-45.0: ["STORAGE", "CONTAINMENT"], -67.0: ["ARCHIVES", "POWER PLANT"],
		-85.0: ["DECONTAMINATION", "SPECIMENS"], -103.0: ["SERVER HALL", "CANTEEN"],
		-121.0: ["DORMITORY", "SURGERY"], -139.0: ["DARKROOM", "GROWTH LAB"],
		-157.0: ["LOADING BAY", "CORE TESTING"]}
	var colors := [Color(0.25, 0.7, 0.75), Color(0.75, 0.55, 0.2), Color(0.75, 0.16, 0.12), Color(0.3, 0.7, 0.35)]
	var index := 0
	for z in names:
		for side in [-1.0, 1.0]:
			var color: Color = colors[(index + (0 if side < 0.0 else 2)) % 4]
			_box(Vector3(0.07, 0.52, 2.5), Vector3(side * 3.8, 3.82, z), _mat(Color(0.03, 0.035, 0.04)))
			_words(str(names[z][0 if side < 0.0 else 1]), Vector3(side * 3.74, 3.82, z), -side * PI * 0.5, 76, color.lightened(0.5))
			_box(Vector3(0.06, 0.08, 0.9), Vector3(side * 3.8, 3.42, z), _mat(color, 1.6))
			for edge in [-1.62, 1.62]:
				_box(Vector3(0.14, 3.5, 0.24), Vector3(side * 3.86, 1.75, z + edge), _mat(Color(0.09, 0.095, 0.1), 0.0, 0.6))
		index += 1

# Fallen things to weave around. Each leaves most of the corridor clear.
func _wreckage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var slab := _mat(Color(0.16, 0.16, 0.15))
	var steel := _mat(Color(0.12, 0.13, 0.14), 0.0, 0.7)
	var cloth := _mat(Color(0.3, 0.33, 0.32))
	var side := 1.0
	var kind := 0
	for z in [-12.0, -31.0, -50.0, -72.0, -91.0, -109.0, -131.0, -142.0]:
		match kind % 3:
			0: # A piece of the ceiling came down, with its pipes.
				_box(Vector3(2.2, 0.22, 1.7), Vector3(side * 2.6, 0.75, z), slab, true, Vector3(0.1, 0.3, side * 0.6))
				for k in range(9):
					var s := rng.randf_range(0.15, 0.55)
					_box(Vector3(s, s * 0.7, s), Vector3(side * rng.randf_range(1.7, 3.5), s * 0.3, z + rng.randf_range(-1.3, 1.3)), slab, false, Vector3(rng.randf(), rng.randf() * TAU, rng.randf()))
				_tube(0.09, 3.4, Vector3(side * 2.4, 3.3, z), steel, Vector3(0.3, 0, side * 0.9))
			1: # An abandoned gurney.
				_box(Vector3(0.9, 0.12, 2.1), Vector3(side * 2.5, 0.85, z), steel, true, Vector3(0, side * 0.35, 0))
				_box(Vector3(0.82, 0.14, 1.7), Vector3(side * 2.5, 0.98, z), cloth, false, Vector3(0, side * 0.35, 0.04))
				for x in [-0.35, 0.35]:
					for dz in [-0.8, 0.8]:
						_tube(0.04, 0.8, Vector3(side * 2.5 + x, 0.4, z + dz), steel)
			2: # A toppled shelf and what it held.
				_box(Vector3(0.6, 2.6, 1.5), Vector3(side * 2.9, 0.9, z), steel, true, Vector3(0, 0, side * 0.95))
				for k in range(12):
					_box(Vector3(0.3, 0.22, 0.24), Vector3(side * rng.randf_range(1.2, 2.8), 0.1, z + rng.randf_range(-1.2, 1.2)), slab, false, Vector3(0, rng.randf() * TAU, 0))
		side = -side
		kind += 1

func _rooms() -> void:
	# Specimen tanks: something stands in each one.
	var glass := _mat(Color(0.25, 0.8, 0.6, 0.2))
	var cap := _mat(Color(0.1, 0.11, 0.12), 0.0, 0.7)
	var flesh := _mat(Color(0.05, 0.08, 0.07))
	for spot in [Vector3(9.5, 0, -81.0), Vector3(12.8, 0, -81.0), Vector3(16.1, 0, -81.0), Vector3(9.5, 0, -89.0), Vector3(12.8, 0, -89.0), Vector3(16.1, 0, -89.0), Vector3(15.5, 0, -135.0), Vector3(15.5, 0, -143.0), Vector3(8.0, 0, -144.5)]:
		_tube(0.95, 0.35, spot + Vector3(0, 0.17, 0), cap)
		_tube(0.95, 0.3, spot + Vector3(0, 3.4, 0), cap)
		_tube(0.8, 2.9, spot + Vector3(0, 1.8, 0), glass)
		_box(Vector3(0.5, 0.75, 0.26), spot + Vector3(0, 1.75, 0), flesh)
		_box(Vector3(0.3, 0.34, 0.3), spot + Vector3(0, 2.33, 0), flesh)
		for x in [-0.14, 0.14]:
			_box(Vector3(0.18, 0.85, 0.2), spot + Vector3(x, 0.95, 0), flesh)
			_box(Vector3(0.13, 0.8, 0.14), spot + Vector3(x * 2.6, 1.6, 0), flesh, false, Vector3(0, 0, x))
		_box(Vector3(1.2, 0.04, 1.2), spot + Vector3(0, 0.37, 0), _mat(Color(0.15, 0.6, 0.45), 1.2))
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var solid := CylinderShape3D.new()
		solid.radius = 0.95
		solid.height = 3.4
		shape.shape = solid
		body.position = spot + Vector3(0, 1.7, 0)
		body.add_child(shape)
		add_child(body)
	# Darkroom: strings of prints under a red lamp. Every one shows two figures.
	var paper := _mat(Color(0.5, 0.47, 0.4))
	var ink := _mat(Color(0.02, 0.02, 0.02))
	for row in range(3):
		var z := -135.0 - row * 3.6
		_box(Vector3(9.0, 0.02, 0.02), Vector3(-11.5, 2.65, z), ink)
		for i in range(9):
			var x := -15.4 + i * 0.98
			_box(Vector3(0.52, 0.66, 0.015), Vector3(x, 2.28, z), paper, false, Vector3(0, 0, sin(i * 7.0 + row) * 0.07))
			for figure in [-0.1, 0.1]:
				_box(Vector3(0.08, 0.28, 0.022), Vector3(x + figure, 2.17, z), ink)
				_box(Vector3(0.07, 0.08, 0.022), Vector3(x + figure, 2.38, z), ink)
	_box(Vector3(0.5, 0.12, 0.5), Vector3(-11.5, 4.5, -139.0), _mat(Color(0.8, 0.05, 0.03), 2.0))
	# Boards and wall writing. Small hints, nothing that gives the mystery away.
	_box(Vector3(0.08, 2.0, 4.4), Vector3(18.3, 2.3, 11.0), _mat(Color(0.5, 0.52, 0.5)))
	_words("PATIENT STABLE\nMEMORY LOSS: EXPECTED\nDO NOT MENTION THE ROAD", Vector3(18.22, 2.3, 11.0), -PI * 0.5, 64, Color(0.08, 0.08, 0.1))
	_words("IT HOLDS ITSELF UP ON THE BIG ONES", Vector3(-18.3, 2.4, -67.0), PI * 0.5, 72, Color(0.55, 0.08, 0.05))
	_words("WHICH ONE OF US WOKE UP?", Vector3(18.3, 2.4, -121.0), -PI * 0.5, 80, Color(0.55, 0.08, 0.05))
	# Canteen and dormitory: chairs where people left in a hurry.
	var seat := _mat(Color(0.2, 0.09, 0.06))
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	for i in range(18):
		var z := rng.randf_range(-109.0, -97.0) if i < 12 else rng.randf_range(-16.0, -2.0)
		var pos := Vector3(rng.randf_range(7.0, 16.0), 0.3, z)
		var tip := rng.randf() < 0.5
		var turn := Vector3(0, rng.randf() * TAU, PI * 0.5 if tip else 0.0)
		var chair := Node3D.new()
		chair.position = pos + Vector3(0, -0.05 if tip else 0.15, 0)
		chair.rotation = turn
		add_child(chair)
		for part in [[Vector3(0.5, 0.07, 0.5), Vector3.ZERO], [Vector3(0.5, 0.6, 0.06), Vector3(0, 0.32, -0.22)], [Vector3(0.4, 0.45, 0.4), Vector3(0, -0.25, 0)]]:
			var piece := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = part[0]
			piece.mesh = mesh
			piece.material_override = seat
			piece.position = part[1]
			piece.visibility_range_end = 45.0
			chair.add_child(piece)
