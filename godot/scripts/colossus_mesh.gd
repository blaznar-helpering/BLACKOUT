extends RefCounted
# Builds the Colossus's body parts: a smooth torso, muscled limbs and cyanite blades.

const TEXTURES := preload("res://scripts/textures.gd")

static var vein: ImageTexture

static func skin(pale := Color(0.5, 0.43, 0.41), deep := Color(0.19, 0.13, 0.15)) -> ShaderMaterial:
	if vein == null:
		var noise := FastNoiseLite.new()
		noise.seed = 66
		noise.frequency = 0.03
		noise.fractal_octaves = 3
		var image := noise.get_seamless_image(256, 256)
		image.generate_mipmaps()
		vein = ImageTexture.create_from_image(image)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/colossus_skin.gdshader")
	material.set_shader_parameter("grain_tex", TEXTURES.surface("rock"))
	material.set_shader_parameter("vein_tex", vein)
	material.set_shader_parameter("pale", pale)
	material.set_shader_parameter("deep", deep)
	return material

static func instance(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

# A limb along +Y from 0 to length: swollen muscle, knotted joints and lumps.
static func limb(length: float, start: float, end: float, bulge: float, seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.55
	var sides := 18
	var rows := 22
	var points: Array[Vector3] = []
	for r in range(-3, rows + 4):
		var t := clampf(float(r) / rows, 0.0, 1.0)
		var radius := lerpf(start, end, t)
		radius *= 1.0 + bulge * pow(sin(PI * clampf(t * 1.25 - 0.05, 0.0, 1.0)), 2.0) + 0.14 * (exp(-t * t * 90.0) + exp(-(1.0 - t) * (1.0 - t) * 90.0))
		var y := t * length
		# Rounded ends so neighbouring parts overlap cleanly.
		if r < 0 or r > rows:
			var over := float(-r if r < 0 else r - rows) / 3.0
			y += (-1.0 if r < 0 else 1.0) * sin(over * PI * 0.5) * radius * 0.9
			radius *= cos(over * PI * 0.5) * 0.98 + 0.02
		for s in range(sides):
			var angle := TAU * s / sides
			var out := Vector3(cos(angle), 0.0, sin(angle))
			var lump := 1.0 + noise.get_noise_3d(out.x * 2.0, y, out.z * 2.0) * 0.3 + sin(angle * 5.0 + t * 3.0) * 0.045
			points.append(Vector3(0, y, 0) + out * radius * lump)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in points:
		builder.add_vertex(p)
	for r in range(rows + 6):
		for s in range(sides):
			var a := r * sides + s
			var b := r * sides + (s + 1) % sides
			for index in [a, b, a + sides, b, b + sides, a + sides]:
				builder.add_index(index)
	builder.generate_normals()
	return builder.commit()

# Torso: capsules melted together and turned into one surface.
static func _capsule_distance(p: Vector3, part: Array) -> float:
	var a: Vector3 = part[0]
	var b: Vector3 = part[1]
	var pa := p - a
	var ba := b - a
	var h := clampf(pa.dot(ba) / maxf(ba.length_squared(), 0.0001), 0.0, 1.0)
	return (pa - ba * h).length() - lerpf(float(part[2]), float(part[3]), h)

static func field(p: Vector3, parts: Array, blend: float) -> float:
	var total := 1000.0
	for part in parts:
		var d := _capsule_distance(p, part)
		var h := clampf(0.5 + 0.5 * (total - d) / blend, 0.0, 1.0)
		total = lerpf(total, d, h) - blend * h * (1.0 - h)
	return total

static func blob(parts: Array, low: Vector3, high: Vector3, cell: float, blend: float) -> ArrayMesh:
	var size := Vector3i(((high - low) / cell).ceil()) + Vector3i.ONE
	var values := PackedFloat32Array()
	values.resize(size.x * size.y * size.z)
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.7
	for z in range(size.z):
		for y in range(size.y):
			for x in range(size.x):
				var p := low + Vector3(x, y, z) * cell
				values[x + size.x * (y + size.y * z)] = field(p, parts, blend) + noise.get_noise_3dv(p) * 0.16
	var corners := [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(1, 1, 1), Vector3i(0, 1, 1)]
	var tets := [[0, 5, 1, 6], [0, 1, 2, 6], [0, 2, 3, 6], [0, 3, 7, 6], [0, 7, 4, 6], [0, 4, 5, 6]]
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at: Array[Vector3] = []
	var value: Array[float] = []
	at.resize(8)
	value.resize(8)
	for z in range(size.z - 1):
		for y in range(size.y - 1):
			for x in range(size.x - 1):
				var below := 0
				for i in range(8):
					var c: Vector3i = Vector3i(x, y, z) + corners[i]
					value[i] = values[c.x + size.x * (c.y + size.y * c.z)]
					at[i] = low + Vector3(c) * cell
					if value[i] < 0.0:
						below += 1
				if below == 0 or below == 8:
					continue
				for tet in tets:
					_march(builder, tet, at, value, values, size, low, cell)
	return builder.commit()

static func _gradient(p: Vector3, values: PackedFloat32Array, size: Vector3i, low: Vector3, cell: float) -> Vector3:
	var c := Vector3i(((p - low) / cell).round()).clamp(Vector3i.ONE, size - Vector3i(2, 2, 2))
	var i := c.x + size.x * (c.y + size.y * c.z)
	var sy := size.x
	var sz := size.x * size.y
	return Vector3(values[i + 1] - values[i - 1], values[i + sy] - values[i - sy], values[i + sz] - values[i - sz]).normalized()

static func _march(builder: SurfaceTool, tet: Array, at: Array[Vector3], value: Array[float], values: PackedFloat32Array, size: Vector3i, low: Vector3, cell: float) -> void:
	var inside: Array = []
	var outside: Array = []
	for i in tet:
		if value[i] < 0.0:
			inside.append(i)
		else:
			outside.append(i)
	if inside.is_empty() or outside.is_empty():
		return
	var edges: Array = []
	if inside.size() == 1:
		edges = [[inside[0], outside[0]], [inside[0], outside[1]], [inside[0], outside[2]]]
	elif outside.size() == 1:
		edges = [[outside[0], inside[0]], [outside[0], inside[1]], [outside[0], inside[2]]]
	else:
		edges = [[inside[0], outside[0]], [inside[0], outside[1]], [inside[1], outside[1]], [inside[1], outside[0]]]
	var points: Array[Vector3] = []
	for edge in edges:
		var a: int = edge[0]
		var b: int = edge[1]
		points.append(at[a].lerp(at[b], value[a] / (value[a] - value[b])))
	var triangles := [[0, 1, 2]] if points.size() == 3 else [[0, 1, 2], [0, 2, 3]]
	for triangle in triangles:
		var a := points[triangle[0]]
		var b := points[triangle[1]]
		var c := points[triangle[2]]
		var out := _gradient((a + b + c) / 3.0, values, size, low, cell)
		# Godot treats clockwise triangles as front faces.
		if (c - a).cross(b - a).dot(out) < 0.0:
			var swap := b
			b = c
			c = swap
		for p in [a, b, c]:
			builder.set_normal(_gradient(p, values, size, low, cell))
			builder.add_vertex(p)

# One flat, six-sided blade, one unit long.
static func blade() -> ArrayMesh:
	var ring: Array[Vector3] = [Vector3(0.11, 0, 0), Vector3(0.06, 0, 0.045), Vector3(-0.06, 0, 0.045), Vector3(-0.11, 0, 0), Vector3(-0.06, 0, -0.045), Vector3(0.06, 0, -0.045)]
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)
	for i in range(6):
		var a := ring[i]
		var b := ring[(i + 1) % 6]
		var top_a := a * 0.85 + Vector3(0, 0.78, 0)
		var top_b := b * 0.85 + Vector3(0, 0.78, 0)
		for p in [a, b, top_a, b, top_b, top_a, top_a, top_b, Vector3(0.03, 1.0, 0)]:
			builder.add_vertex(p)
	builder.generate_normals()
	return builder.commit()

# Crusts a length of limb with blades leaning towards the far end.
static func crystals(length: float, radius: float, count: int, seed_value: int, red := false) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mesh := blade()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/cyanite.gdshader")
	if red:
		material.set_shader_parameter("dark_tone", Vector3(0.2, 0.004, 0.015))
		material.set_shader_parameter("light_tone", Vector3(0.9, 0.03, 0.08))
		material.set_shader_parameter("shine", Vector3(0.9, 0.35, 0.3))
	mesh.surface_set_material(0, material)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = count
	for i in range(count):
		var angle := i * 2.399 + rng.randf_range(-0.3, 0.3)
		var y := (float(i) + rng.randf()) / count * length
		var out := Vector3(cos(angle), 0, sin(angle))
		var lean := (out + Vector3(0, rng.randf_range(0.2, 1.1), 0)).normalized()
		var tall := rng.randf_range(0.8, 2.1) * (1.0 if i % 7 != 0 else 1.7)
		var turn := Basis(Quaternion(Vector3.UP, lean)) * Basis(Vector3.UP, rng.randf() * TAU)
		multi.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(tall * 0.9, tall, tall * 0.9)), Vector3(0, y, 0) + out * radius * 0.75))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	return node
