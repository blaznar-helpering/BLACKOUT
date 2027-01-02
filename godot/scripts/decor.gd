extends RefCounted
# Set dressing: facility clutter, rocky cliffs, pines, ferns, fireflies and dust.

const TEXTURES := preload("res://scripts/textures.gd")

static func _mat(color: Color, kind := "") -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	if kind != "":
		material.albedo_texture = TEXTURES.surface(kind)
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.4
	return material

static func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	node.visibility_range_end = 70.0
	parent.add_child(node)
	return node

static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

static func _pipe(radius: float, length: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	return mesh

static func facility(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var steel := _mat(Color(0.3, 0.34, 0.36), "rock")
	var rust := _mat(Color(0.25, 0.14, 0.09), "rock")
	var black := _mat(Color(0.02, 0.02, 0.02))
	var paper := _mat(Color(0.55, 0.55, 0.5))
	var frame := _mat(Color(0.06, 0.05, 0.04))
	var print_mat := _mat(Color(0.3, 0.27, 0.22), "ground")
	# Long ceiling pipes and brackets.
	for x in [-3.3, -2.9, 3.25]:
		_mesh(parent, _pipe(0.11 if x != -2.9 else 0.06, 204.0), rust if x == -2.9 else steel, Vector3(x, 4.3, -68.0), Vector3(PI * 0.5, 0, 0))
	for i in range(46):
		var z := 33.0 - i * 4.4
		_mesh(parent, _box(Vector3(1.0, 0.08, 0.14)), black, Vector3(-3.15, 4.45, z))
		# Hanging cable loops.
		if i % 3 == 0:
			var side := -1.0 if i % 2 == 0 else 1.0
			for j in range(6):
				var t := j / 5.0
				_mesh(parent, _pipe(0.018, 0.34), black, Vector3(side * (3.6 - t * 1.4), 4.5 - sin(t * PI) * 0.9, z - 1.0), Vector3(0, 0, side * (PI * 0.5 + cos(t * PI) * 0.9)))
	# Papers and rubble pushed against the walls.
	for i in range(280):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(1.4, 3.6), -0.04, rng.randf_range(-166.0, 30.0))
		if i % 3 == 0:
			var size := rng.randf_range(0.08, 0.28)
			_mesh(parent, _box(Vector3(size, size * 0.6, size)), steel, pos + Vector3(side * 0.2, size * 0.2, 0), Vector3(rng.randf(), rng.randf() * TAU, rng.randf()))
		else:
			_mesh(parent, _box(Vector3(0.22, 0.005, 0.3)), paper, pos, Vector3(0, rng.randf() * TAU, 0))
	# Wall vents, and the photographs the story keeps returning to.
	for i in range(20):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z: float = [-3.0, -15.0, -21.0, -33.0, -39.0, -51.0, -57.0, -61.0, -73.0, -79.0, 5.0, 17.0, -95.0, -99.0, -113.0, -117.0, -131.0, -133.0, -149.0, -163.0][i]
		var x := side * 3.82
		_mesh(parent, _box(Vector3(0.04, 0.62, 0.5)), frame, Vector3(x, 1.9, z), Vector3(rng.randf_range(-0.09, 0.09), 0, 0))
		_mesh(parent, _box(Vector3(0.02, 0.48, 0.38)), print_mat, Vector3(x - side * 0.025, 1.9, z))
		for figure in [-0.07, 0.07]:
			_mesh(parent, _box(Vector3(0.008, 0.2, 0.06)), black, Vector3(x - side * 0.038, 1.84, z + figure))
			_mesh(parent, _box(Vector3(0.008, 0.06, 0.05)), black, Vector3(x - side * 0.038, 1.99, z + figure))
		for slat in range(5):
			_mesh(parent, _box(Vector3(0.06, 0.035, 0.9)), steel, Vector3(x, 3.35 + slat * 0.08, z + 1.4), Vector3(0, 0, side * 0.5))
		_mesh(parent, _pipe(0.09, 0.55), _mat(Color(0.35, 0.03, 0.02)), Vector3(side * 3.65, 0.28, z - 1.3))

static func rock(size: Vector3, seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.22
	var source := BoxMesh.new()
	source.size = size
	source.subdivide_width = 7
	source.subdivide_height = 7
	source.subdivide_depth = 9
	var arrays := source.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in range(points.size()):
		var p := points[i]
		points[i] = p + Vector3(noise.get_noise_3d(p.x, p.y, p.z), noise.get_noise_3d(p.y + 31.0, p.z, p.x) * 0.6, noise.get_noise_3d(p.z + 67.0, p.x, p.y)) * 2.6
	arrays[Mesh.ARRAY_VERTEX] = points
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	builder.set_smooth_group(-1)
	for index in indices:
		builder.add_vertex(points[index])
	builder.generate_normals()
	return builder.commit()

static func dust(player: Node3D) -> void:
	var mote := _box(Vector3(0.008, 0.008, 0.008))
	var material := _mat(Color(0.5, 0.55, 0.6))
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = mote
	particles.amount = 90
	particles.lifetime = 8.0
	particles.preprocess = 8.0
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(3.5, 1.5, 4.0)
	particles.gravity = Vector3(0, -0.015, 0)
	particles.initial_velocity_min = 0.02
	particles.initial_velocity_max = 0.09
	particles.spread = 180.0
	particles.position = Vector3(0, 1.6, 0)
	player.add_child(particles)
