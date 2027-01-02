extends RefCounted
# A 3D model for every item. The same model is held in the hand and rendered as its icon.
# Tools: grip at the origin, shaft up +Y, cutting edge facing forward (-Z).

const TEXTURES := preload("res://scripts/textures.gd")
const CRYSTAL := preload("res://scripts/colossus_mesh.gd")

static var mats := {}

static func mat(name: String) -> StandardMaterial3D:
	if mats.has(name):
		return mats[name]
	# [colour, metal, roughness, texture, glow]
	var styles := {
		"wood": [Color(0.5, 0.31, 0.16), 0.0, 0.8, "bark", 0.0], "darkwood": [Color(0.27, 0.16, 0.09), 0.0, 0.7, "bark", 0.0],
		"stone": [Color(0.52, 0.52, 0.5), 0.0, 0.95, "rock", 0.0], "flint": [Color(0.3, 0.31, 0.34), 0.1, 0.45, "rock", 0.0],
		"steel": [Color(0.68, 0.72, 0.76), 0.45, 0.28, "", 0.0], "edge": [Color(0.92, 0.95, 0.98), 0.4, 0.18, "", 0.0],
		"iron": [Color(0.32, 0.34, 0.37), 0.4, 0.45, "rock", 0.0], "brass": [Color(0.75, 0.55, 0.22), 0.45, 0.35, "", 0.0],
		"leather": [Color(0.38, 0.22, 0.12), 0.0, 0.7, "ground", 0.0], "darkleather": [Color(0.18, 0.1, 0.06), 0.0, 0.65, "", 0.0],
		"cord": [Color(0.72, 0.62, 0.42), 0.0, 0.9, "", 0.0], "string": [Color(0.9, 0.9, 0.85), 0.0, 0.6, "", 0.0],
		"cloth": [Color(0.55, 0.58, 0.66), 0.0, 1.0, "ground", 0.0], "white": [Color(0.9, 0.88, 0.8), 0.0, 0.9, "", 0.0],
		"red": [Color(0.75, 0.08, 0.06), 0.0, 0.6, "", 0.0], "black": [Color(0.03, 0.03, 0.03), 0.0, 0.4, "", 0.0],
		"cyan": [Color(0.08, 0.42, 0.95), 0.2, 0.12, "", 0.55], "cyan_dark": [Color(0.04, 0.12, 0.34), 0.4, 0.3, "", 0.1], "cyan_light": [Color(0.5, 0.85, 1.0), 0.1, 0.1, "", 1.0],
		"crimson": [Color(0.88, 0.04, 0.09), 0.2, 0.12, "", 0.55], "crimson_dark": [Color(0.3, 0.02, 0.04), 0.4, 0.3, "", 0.1], "crimson_light": [Color(1.0, 0.45, 0.35), 0.1, 0.1, "", 1.0],
		"water": [Color(0.15, 0.55, 0.85, 0.75), 0.0, 0.1, "", 0.15], "glass": [Color(0.75, 0.9, 0.95, 0.35), 0.0, 0.05, "", 0.0],
		"rawfish": [Color(0.46, 0.62, 0.72), 0.3, 0.3, "", 0.0], "cooked": [Color(0.66, 0.36, 0.13), 0.0, 0.55, "ground", 0.0],
		"rawmeat": [Color(0.74, 0.2, 0.24), 0.0, 0.45, "ground", 0.0], "teal": [Color(0.08, 0.5, 0.55), 0.3, 0.3, "", 0.2],
		"endgrain": [Color(0.85, 0.66, 0.4), 0.0, 0.85, "", 0.0]}
	var style: Array = styles[name]
	var material := StandardMaterial3D.new()
	material.albedo_color = style[0]
	material.metallic = style[1]
	material.roughness = style[2]
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if style[3] != "":
		material.albedo_texture = TEXTURES.surface(style[3])
		material.albedo_color = (style[0] as Color) * 1.25
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 3.0
	if float(style[4]) > 0.0:
		material.emission_enabled = true
		material.emission = style[0]
		material.emission_energy_multiplier = style[4]
	if (style[0] as Color).a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[name] = material
	return material

static func _add(root: Node3D, mesh: Mesh, material: String, pos := Vector3.ZERO, rot := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat(material)
	node.position = pos
	node.rotation = rot
	node.scale = size
	root.add_child(node)
	return node

static func box(root: Node3D, size: Vector3, pos: Vector3, material: String, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(root, mesh, material, pos, rot)

static func rod(root: Node3D, bottom: float, top: float, length: float, pos: Vector3, material: String, rot := Vector3.ZERO, sides := 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = length
	mesh.radial_segments = sides
	return _add(root, mesh, material, pos, rot)

static func ball(root: Node3D, radius: float, pos: Vector3, material: String, size := Vector3.ONE, half := false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius if half else radius * 2.0
	mesh.is_hemisphere = half
	mesh.radial_segments = 14
	mesh.rings = 7
	return _add(root, mesh, material, pos, Vector3.ZERO, size)

# A rod between two points.
static func link(root: Node3D, from: Vector3, to: Vector3, radius: float, material: String) -> void:
	var node := rod(root, radius, radius, from.distance_to(to) * 1.08, (from + to) * 0.5, material, Vector3.ZERO, 8)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())

static func _tri(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.dot(out) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	for p in [a, b, c]:
		builder.set_normal(normal.normalized())
		builder.add_vertex(p)

# A flat shape with bevelled edges. Points are (forward, up); "edge" colours the bevel.
static func slab(root: Node3D, points: Array, thickness: float, material: String, edge := "", bevel := 0.012, pos := Vector3.ZERO) -> void:
	var outline := PackedVector2Array(points)
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var count := outline.size()
	var inner := PackedVector2Array()
	for i in range(count):
		var before := (outline[i] - outline[(i + count - 1) % count]).normalized()
		var after := (outline[(i + 1) % count] - outline[i]).normalized()
		var left := Vector2(-before.y, before.x)
		var bisector := left + Vector2(-after.y, after.x)
		bisector = left if bisector.length() < 0.1 else bisector.normalized()
		inner.append(outline[i] + bisector * bevel / maxf(0.4, bisector.dot(left)))
	var triangles := Geometry2D.triangulate_polygon(inner)
	if triangles.is_empty():
		inner = outline
		triangles = Geometry2D.triangulate_polygon(outline)
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := thickness * 0.5
	for side in [1.0, -1.0]:
		for t in range(0, triangles.size(), 3):
			var p: Array[Vector3] = []
			for k in range(3):
				var v := inner[triangles[t + k]]
				p.append(Vector3(side * half, v.y, -v.x))
			_tri(face, p[0], p[1], p[2], Vector3(side, 0, 0))
	for i in range(count):
		var j := (i + 1) % count
		var along := outline[j] - outline[i]
		var away := Vector3(0, -along.x, -along.y).normalized()
		var a := Vector3(0, outline[i].y, -outline[i].x)
		var b := Vector3(0, outline[j].y, -outline[j].x)
		for side in [1.0, -1.0]:
			var c := Vector3(side * half, inner[j].y, -inner[j].x)
			var d := Vector3(side * half, inner[i].y, -inner[i].x)
			_tri(rim, a, b, c, away + Vector3(side, 0, 0))
			_tri(rim, a, c, d, away + Vector3(side, 0, 0))
	_add(root, face.commit(), material, pos)
	_add(root, rim.commit(), edge if edge != "" else material, pos)

static func _wrap(root: Node3D, from: float, to: float, radius: float, material: String) -> void:
	var y := from
	while y < to:
		rod(root, radius, radius, 0.014, Vector3(0, y, 0), material, Vector3(0.18, 0, 0))
		y += 0.022

static func _haft(root: Node3D, bottom: float, top: float, material := "wood") -> void:
	rod(root, 0.02, 0.016, top - bottom, Vector3(0, (top + bottom) * 0.5, 0), material)
	_wrap(root, -0.06, 0.07, 0.023, "darkleather")
	ball(root, 0.025, Vector3(0, bottom, 0), material, Vector3(1, 0.6, 1))

static func _shards(root: Node3D, material: String, spots: Array) -> void:
	var mesh := CRYSTAL.blade()
	for spot in spots:
		var node := _add(root, mesh, material, spot[0])
		node.quaternion = Quaternion(Vector3.UP, (spot[1] as Vector3).normalized())
		node.scale = Vector3.ONE * float(spot[2])

static func _tool(root: Node3D, id: String) -> void:
	match id:
		"stone_axe":
			_haft(root, -0.12, 0.33)
			slab(root, [Vector2(-0.07, 0.24), Vector2(0.02, 0.22), Vector2(0.12, 0.2), Vector2(0.15, 0.27), Vector2(0.11, 0.34), Vector2(0.01, 0.32), Vector2(-0.08, 0.3)], 0.05, "stone", "flint", 0.02)
			_wrap(root, 0.22, 0.34, 0.028, "cord")
		"hatchet":
			_haft(root, -0.12, 0.34, "darkwood")
			slab(root, [Vector2(-0.07, 0.24), Vector2(0.03, 0.245), Vector2(0.09, 0.19), Vector2(0.14, 0.17), Vector2(0.17, 0.26), Vector2(0.145, 0.36), Vector2(0.08, 0.33), Vector2(0.02, 0.315), Vector2(-0.07, 0.31)], 0.034, "iron", "edge", 0.022)
			ball(root, 0.012, Vector3(0.02, 0.28, 0), "brass")
		"stone_pickaxe":
			_haft(root, -0.12, 0.38)
			slab(root, [Vector2(-0.22, 0.31), Vector2(-0.07, 0.37), Vector2(0.06, 0.39), Vector2(0.23, 0.3), Vector2(0.07, 0.32), Vector2(-0.05, 0.31)], 0.045, "stone", "flint", 0.014)
			_wrap(root, 0.3, 0.4, 0.028, "cord")
		"pickaxe":
			_haft(root, -0.12, 0.38, "darkwood")
			slab(root, [Vector2(-0.27, 0.27), Vector2(-0.16, 0.36), Vector2(-0.04, 0.4), Vector2(0.06, 0.4), Vector2(0.18, 0.36), Vector2(0.29, 0.27), Vector2(0.15, 0.33), Vector2(0.04, 0.345), Vector2(-0.04, 0.345), Vector2(-0.15, 0.32)], 0.034, "iron", "edge", 0.012)
			box(root, Vector3(0.05, 0.08, 0.06), Vector3(0, 0.37, 0), "steel")
		"stone_knife":
			_haft(root, -0.07, 0.06)
			slab(root, [Vector2(-0.025, 0.06), Vector2(0.03, 0.06), Vector2(0.045, 0.13), Vector2(0.025, 0.17), Vector2(0.03, 0.21), Vector2(0.0, 0.26), Vector2(-0.02, 0.18), Vector2(-0.035, 0.12)], 0.022, "flint", "stone", 0.01)
			_wrap(root, 0.04, 0.09, 0.026, "cord")
		"knife":
			_haft(root, -0.07, 0.06, "darkwood")
			box(root, Vector3(0.028, 0.018, 0.085), Vector3(0, 0.07, 0), "brass")
			slab(root, [Vector2(-0.022, 0.08), Vector2(0.026, 0.08), Vector2(0.032, 0.2), Vector2(0.012, 0.28), Vector2(-0.018, 0.31), Vector2(-0.022, 0.2)], 0.012, "steel", "edge", 0.014)
		"stone_spear", "spear":
			var metal := id == "spear"
			rod(root, 0.017, 0.013, 1.15, Vector3(0, 0.24, 0), "darkwood" if metal else "wood")
			_wrap(root, -0.06, 0.07, 0.021, "darkleather")
			_wrap(root, 0.74, 0.82, 0.021, "brass" if metal else "cord")
			if metal:
				slab(root, [Vector2(-0.02, 0.82), Vector2(0.02, 0.82), Vector2(0.06, 0.9), Vector2(0.0, 1.05), Vector2(-0.06, 0.9)], 0.014, "steel", "edge", 0.018)
			else:
				slab(root, [Vector2(-0.025, 0.81), Vector2(0.02, 0.8), Vector2(0.05, 0.87), Vector2(0.03, 0.9), Vector2(0.0, 1.0), Vector2(-0.045, 0.88)], 0.028, "flint", "stone", 0.012)
		"stone_sword":
			# A wooden paddle set with chipped stone teeth.
			_haft(root, -0.09, 0.09)
			box(root, Vector3(0.04, 0.025, 0.12), Vector3(0, 0.095, 0), "darkwood")
			slab(root, [Vector2(-0.03, 0.1), Vector2(0.03, 0.1), Vector2(0.046, 0.52), Vector2(0.025, 0.6), Vector2(-0.025, 0.6), Vector2(-0.046, 0.52)], 0.028, "wood", "darkwood", 0.008)
			for i in range(5):
				var y := 0.17 + i * 0.08
				for side in [-1.0, 1.0]:
					slab(root, [Vector2(side * 0.035, y), Vector2(side * 0.085, y + 0.035), Vector2(side * 0.04, y + 0.06)], 0.016, "flint", "stone", 0.005)
		"sword":
			_haft(root, -0.09, 0.09, "darkwood")
			ball(root, 0.032, Vector3(0, -0.11, 0), "brass")
			slab(root, [Vector2(-0.11, 0.075), Vector2(-0.03, 0.095), Vector2(0.03, 0.095), Vector2(0.11, 0.075), Vector2(0.105, 0.115), Vector2(0.03, 0.125), Vector2(-0.03, 0.125), Vector2(-0.105, 0.115)], 0.03, "brass", "", 0.006)
			slab(root, [Vector2(-0.032, 0.125), Vector2(0.032, 0.125), Vector2(0.028, 0.6), Vector2(0.0, 0.68), Vector2(-0.028, 0.6)], 0.016, "steel", "edge", 0.017)
			box(root, Vector3(0.019, 0.38, 0.008), Vector3(0, 0.34, 0), "iron")
		"cyan_blade":
			_haft(root, -0.09, 0.09, "darkwood")
			ball(root, 0.032, Vector3(0, -0.11, 0), "cyan_light")
			slab(root, [Vector2(-0.07, 0.08), Vector2(0.0, 0.1), Vector2(0.13, 0.06), Vector2(0.09, 0.14), Vector2(-0.02, 0.15), Vector2(-0.1, 0.17)], 0.04, "cyan_dark", "steel", 0.008)
			slab(root, [Vector2(-0.03, 0.13), Vector2(0.04, 0.13), Vector2(0.085, 0.3), Vector2(0.055, 0.34), Vector2(0.095, 0.5), Vector2(0.03, 0.74), Vector2(0.0, 0.62), Vector2(-0.04, 0.45), Vector2(-0.02, 0.3)], 0.02, "cyan", "cyan_light", 0.018)
			_shards(root, "cyan", [[Vector3(0, 0.1, -0.03), Vector3(0, 0.6, -0.8), 0.11], [Vector3(0, 0.1, 0.04), Vector3(0, 0.8, 0.6), 0.09]])
		"red_blade":
			_haft(root, -0.11, 0.1, "darkwood")
			ball(root, 0.035, Vector3(0, -0.13, 0), "crimson_light")
			box(root, Vector3(0.05, 0.035, 0.15), Vector3(0, 0.11, 0), "crimson_dark")
			slab(root, [Vector2(-0.04, 0.12), Vector2(0.06, 0.12), Vector2(0.11, 0.2), Vector2(0.085, 0.25), Vector2(0.15, 0.36), Vector2(0.12, 0.4), Vector2(0.17, 0.55), Vector2(0.08, 0.68), Vector2(-0.05, 0.6), Vector2(-0.045, 0.3)], 0.034, "crimson", "crimson_light", 0.024)
			slab(root, [Vector2(-0.035, 0.14), Vector2(0.01, 0.14), Vector2(0.0, 0.56), Vector2(-0.035, 0.54)], 0.044, "crimson_dark", "", 0.006)
		"hammer":
			_haft(root, -0.12, 0.3, "darkwood")
			box(root, Vector3(0.085, 0.085, 0.15), Vector3(0, 0.29, 0), "iron")
			for z in [-0.085, 0.085]:
				box(root, Vector3(0.095, 0.095, 0.025), Vector3(0, 0.29, z), "steel")
		"fishing_rod":
			rod(root, 0.016, 0.005, 1.25, Vector3(0, 0.53, 0), "darkwood")
			_wrap(root, -0.09, 0.08, 0.02, "leather")
			rod(root, 0.035, 0.035, 0.03, Vector3(0.028, 0.14, 0), "steel", Vector3(0, 0, PI * 0.5))
			link(root, Vector3(0, 1.15, 0), Vector3(0, 0.55, -0.25), 0.0015, "string")
			ball(root, 0.022, Vector3(0, 0.54, -0.255), "red")

static func _bow(root: Node3D, id: String) -> void:
	var limb: String = {"bow": "wood", "longbow": "darkwood", "cyan_bow": "cyan", "red_bow": "crimson"}[id]
	var half: float = 0.28 if id == "bow" else 0.37
	var points: Array[Vector3] = []
	for i in range(13):
		var s := (i - 6) / 6.0
		# A recurve: the tips flick forward again on the better bows.
		var flick := 0.06 * maxf(0.0, absf(s) - 0.7) / 0.3 if id != "bow" else 0.0
		points.append(Vector3(0, 0.04 + s * half, s * s * 0.12 - 0.03 - flick))
	for i in range(12):
		link(root, points[i], points[i + 1], 0.019 - absf(i - 5.5) * 0.0018, limb)
	_wrap(root, -0.02, 0.1, 0.025, "darkleather")
	link(root, points[0], points[12], 0.0022, "cyan_light" if id == "cyan_bow" else ("crimson_light" if id == "red_bow" else "string"))
	var tip := "brass" if id == "longbow" else ("steel" if id == "bow" else limb)
	for end in [points[0], points[12]]:
		ball(root, 0.016, end, tip)
	if id == "cyan_bow" or id == "red_bow":
		var dark := "cyan_dark" if id == "cyan_bow" else "crimson_dark"
		for s in [-1.0, 1.0]:
			box(root, Vector3(0.035, 0.07, 0.035), Vector3(0, 0.04 + s * 0.11, -0.025), dark)
			_shards(root, limb, [[Vector3(0, 0.04 + s * half * 0.55, 0.0), Vector3(0, s * 0.7, -0.7), 0.13], [Vector3(0, 0.04 + s * half * 0.8, 0.03), Vector3(0, s, -0.5), 0.09]])

# [main, trim, accent] for each armour tier.
static func tier(id: String) -> Array:
	if id.begins_with("hide_"):
		return ["leather", "darkleather", "cord"]
	if id.begins_with("cyan_"):
		return ["cyan_dark", "cyan", "cyan_light"]
	if id.begins_with("red_"):
		return ["crimson_dark", "crimson", "crimson_light"]
	return ["iron", "steel", "brass"]

static func _armor(root: Node3D, id: String, slot: String) -> void:
	var colors := tier(id)
	var main: String = colors[0]
	var trim: String = colors[1]
	var accent: String = colors[2]
	var ore := id.begins_with("cyan_") or id.begins_with("red_")
	match slot:
		"head":
			ball(root, 0.16, Vector3(0, 0.0, 0), main, Vector3(1, 1.15, 1.05), true)
			rod(root, 0.17, 0.165, 0.035, Vector3(0, 0.0, 0), trim, Vector3.ZERO, 16)
			for x in [-0.125, 0.125]:
				box(root, Vector3(0.05, 0.13, 0.12), Vector3(x, -0.065, 0.02), main)
			if id.begins_with("hide_"):
				ball(root, 0.035, Vector3(0, 0.19, 0), accent)
			else:
				box(root, Vector3(0.03, 0.11, 0.03), Vector3(0, -0.055, -0.165), trim)
				slab(root, [Vector2(-0.12, 0.13), Vector2(0.09, 0.16), Vector2(0.06, 0.23), Vector2(-0.07, 0.24)], 0.025, trim, accent, 0.008)
			if ore:
				_shards(root, trim, [[Vector3(-0.13, 0.07, 0), Vector3(-0.7, 0.8, 0.2), 0.14], [Vector3(0.13, 0.07, 0), Vector3(0.7, 0.8, 0.2), 0.14]])
		"chest":
			box(root, Vector3(0.28, 0.3, 0.13), Vector3(0, 0.0, 0), main)
			box(root, Vector3(0.3, 0.045, 0.15), Vector3(0, -0.15, 0), "darkleather")
			box(root, Vector3(0.06, 0.05, 0.02), Vector3(0, -0.15, -0.08), accent)
			for x in [-0.075, 0.075]:
				box(root, Vector3(0.12, 0.13, 0.04), Vector3(x, 0.06, -0.075), trim, Vector3(0.08, 0, 0))
				ball(root, 0.085, Vector3(x * 2.35, 0.13, 0), trim, Vector3(1.0, 0.8, 1.05), true)
				box(root, Vector3(0.05, 0.08, 0.1), Vector3(x * 0.9, 0.17, 0), main)
			for i in range(3):
				box(root, Vector3(0.22 - i * 0.02, 0.028, 0.02), Vector3(0, -0.035 - i * 0.032, -0.072), trim)
			if ore:
				_shards(root, trim, [[Vector3(0, 0.06, -0.09), Vector3(0, 1, -0.25), 0.1], [Vector3(-0.19, 0.17, 0), Vector3(-0.6, 0.8, 0), 0.13], [Vector3(0.19, 0.17, 0), Vector3(0.6, 0.8, 0), 0.13]])
		"hands":
			for x in [-0.09, 0.09]:
				rod(root, 0.052, 0.07, 0.13, Vector3(x, -0.07, 0), main)
				rod(root, 0.074, 0.074, 0.025, Vector3(x, -0.005, 0), trim)
				box(root, Vector3(0.1, 0.09, 0.075), Vector3(x, 0.07, 0), main)
				box(root, Vector3(0.105, 0.028, 0.085), Vector3(x, 0.1, 0), trim)
				for f in range(4):
					box(root, Vector3(0.021, 0.07, 0.032), Vector3(x - 0.037 + f * 0.025, 0.145, 0), main)
				box(root, Vector3(0.028, 0.065, 0.032), Vector3(x + signf(x) * -0.065, 0.075, 0), main, Vector3(0, 0, signf(x) * -0.6))
				if ore:
					_shards(root, trim, [[Vector3(x, 0.09, -0.04), Vector3(0, 0.7, -0.7), 0.08]])
		"feet":
			for x in [-0.08, 0.08]:
				rod(root, 0.057, 0.066, 0.2, Vector3(x, 0.07, 0.04), main)
				rod(root, 0.071, 0.071, 0.03, Vector3(x, 0.17, 0.04), trim)
				box(root, Vector3(0.12, 0.075, 0.2), Vector3(x, -0.045, -0.01), main)
				ball(root, 0.062, Vector3(x, -0.045, -0.1), trim if not id.begins_with("hide_") else main, Vector3(1, 0.65, 1))
				box(root, Vector3(0.13, 0.028, 0.27), Vector3(x, -0.095, -0.03), "black")
				box(root, Vector3(0.125, 0.025, 0.06), Vector3(x, -0.01, -0.01), accent)
				if ore:
					_shards(root, trim, [[Vector3(x + signf(x) * 0.06, 0.05, 0.05), Vector3(signf(x), 0.8, 0.2), 0.09]])

static func _arrow(root: Node3D, x: float, tilt: float) -> void:
	var arrow := Node3D.new()
	arrow.position.x = x
	arrow.rotation.x = tilt
	root.add_child(arrow)
	rod(arrow, 0.008, 0.008, 0.52, Vector3.ZERO, "wood")
	slab(arrow, [Vector2(-0.028, 0.25), Vector2(0.028, 0.25), Vector2(0.0, 0.33)], 0.008, "steel", "edge", 0.006)
	for side in [-1.0, 1.0]:
		slab(arrow, [Vector2(0.0, -0.25), Vector2(side * 0.035, -0.28), Vector2(side * 0.035, -0.18), Vector2(0.0, -0.15)], 0.004, "red", "", 0.002)

static func _goods(root: Node3D, id: String) -> void:
	match id:
		"timber":
			for spot in [Vector3(0, -0.06, -0.08), Vector3(0, -0.06, 0.08), Vector3(0, 0.07, 0)]:
				rod(root, 0.075, 0.075, 0.42, spot, "wood", Vector3(0, 0, PI * 0.5))
				for x in [-0.212, 0.212]:
					rod(root, 0.064, 0.064, 0.006, spot + Vector3(x, 0, 0), "endgrain", Vector3(0, 0, PI * 0.5))
					rod(root, 0.028, 0.028, 0.009, spot + Vector3(x, 0, 0), "wood", Vector3(0, 0, PI * 0.5))
		"stone":
			ball(root, 0.13, Vector3(0, 0, -0.06), "stone", Vector3(1, 0.75, 1.1))
			ball(root, 0.09, Vector3(0, -0.03, 0.12), "flint", Vector3(0.9, 0.8, 1))
			ball(root, 0.07, Vector3(0, 0.09, 0.05), "stone", Vector3(1.1, 0.8, 0.9))
		"scrap":
			slab(root, [Vector2(-0.17, -0.06), Vector2(0.02, -0.12), Vector2(0.06, 0.04), Vector2(-0.1, 0.12)], 0.03, "iron", "steel")
			slab(root, [Vector2(-0.02, -0.04), Vector2(0.18, -0.09), Vector2(0.15, 0.1), Vector2(0.04, 0.13)], 0.05, "steel", "iron")
			rod(root, 0.07, 0.07, 0.03, Vector3(0.05, 0.01, 0.02), "brass", Vector3(0, 0, PI * 0.5), 9)
			rod(root, 0.025, 0.025, 0.04, Vector3(0.055, 0.01, 0.02), "black", Vector3(0, 0, PI * 0.5))
		"cloth":
			rod(root, 0.1, 0.1, 0.3, Vector3.ZERO, "cloth", Vector3(PI * 0.5, 0, 0), 16)
			box(root, Vector3(0.02, 0.2, 0.28), Vector3(0.095, -0.09, 0), "cloth")
			rod(root, 0.104, 0.104, 0.03, Vector3.ZERO, "cord", Vector3(PI * 0.5, 0, 0), 16)
		"hide":
			slab(root, [Vector2(-0.2, 0.17), Vector2(-0.08, 0.11), Vector2(0.08, 0.11), Vector2(0.2, 0.17), Vector2(0.13, 0.0), Vector2(0.22, -0.16), Vector2(0.07, -0.1), Vector2(-0.07, -0.1), Vector2(-0.22, -0.16), Vector2(-0.13, 0.0)], 0.03, "leather", "darkleather", 0.02)
		"bandage":
			rod(root, 0.1, 0.1, 0.13, Vector3.ZERO, "white", Vector3(0, 0, PI * 0.5), 18)
			rod(root, 0.035, 0.035, 0.135, Vector3.ZERO, "cord", Vector3(0, 0, PI * 0.5))
			for size in [Vector3(0.004, 0.11, 0.032), Vector3(0.004, 0.032, 0.11)]:
				box(root, size, Vector3(0.068, 0, 0), "red")
				box(root, size, Vector3(-0.068, 0, 0), "red")
			box(root, Vector3(0.11, 0.012, 0.16), Vector3(0, -0.095, -0.06), "white")
		"boiled_water":
			rod(root, 0.085, 0.085, 0.22, Vector3(0, -0.01, 0), "glass", Vector3.ZERO, 16)
			rod(root, 0.076, 0.076, 0.15, Vector3(0, -0.04, 0), "water", Vector3.ZERO, 16)
			rod(root, 0.085, 0.035, 0.06, Vector3(0, 0.13, 0), "glass")
			rod(root, 0.038, 0.038, 0.06, Vector3(0, 0.18, 0), "darkwood")
		"raw_fish", "cooked_fish":
			var flesh := "rawfish" if id == "raw_fish" else "cooked"
			slab(root, [Vector2(-0.14, 0.0), Vector2(-0.05, 0.08), Vector2(0.09, 0.075), Vector2(0.19, 0.0), Vector2(0.09, -0.08), Vector2(-0.05, -0.08)], 0.075, flesh, "", 0.035)
			slab(root, [Vector2(-0.12, 0.0), Vector2(-0.22, 0.09), Vector2(-0.19, 0.0), Vector2(-0.22, -0.09)], 0.025, flesh, "", 0.008)
			slab(root, [Vector2(-0.03, 0.07), Vector2(0.06, 0.07), Vector2(0.0, 0.13)], 0.012, flesh, "", 0.004)
			for x in [-0.04, 0.04]:
				ball(root, 0.016, Vector3(x, 0.02, -0.12), "white")
				ball(root, 0.009, Vector3(x * 1.25, 0.02, -0.125), "black")
		"raw_meat", "cooked_meat":
			var flesh := "rawmeat" if id == "raw_meat" else "cooked"
			ball(root, 0.13, Vector3(0, 0.05, -0.04), flesh, Vector3(0.85, 1.0, 1.05))
			link(root, Vector3(0, -0.02, 0.04), Vector3(0, -0.17, 0.18), 0.028, "white")
			for z in [-0.028, 0.028]:
				ball(root, 0.036, Vector3(0, -0.18, 0.19 + z), "white")
		"arrow":
			_arrow(root, -0.02, -0.18)
			_arrow(root, 0.0, 0.0)
			_arrow(root, 0.02, 0.18)
		"cyanite", "orishanite":
			var ore := "cyan" if id == "cyanite" else "crimson"
			ball(root, 0.11, Vector3(0, -0.1, 0), "flint", Vector3(1, 0.55, 1.2))
			_shards(root, ore, [[Vector3(0, -0.11, 0), Vector3(0, 1, 0.05), 0.33], [Vector3(0, -0.1, -0.05), Vector3(0.1, 0.7, -0.6), 0.22], [Vector3(0, -0.1, 0.05), Vector3(-0.1, 0.7, 0.65), 0.24], [Vector3(0.04, -0.1, 0), Vector3(0.6, 0.6, 0.2), 0.16]])
		"security_keycard":
			box(root, Vector3(0.012, 0.24, 0.36), Vector3.ZERO, "teal")
			box(root, Vector3(0.016, 0.07, 0.08), Vector3(0, 0.02, -0.09), "brass")
			box(root, Vector3(0.016, 0.022, 0.28), Vector3(0, -0.07, 0), "white")
		"core_a", "core_b", "core_c":
			rod(root, 0.09, 0.09, 0.25, Vector3.ZERO, "iron")
			for y in [-0.14, 0.14]:
				rod(root, 0.11, 0.11, 0.035, Vector3(0, y, 0), "steel")
			rod(root, 0.096, 0.096, {"core_a": 0.04, "core_b": 0.08, "core_c": 0.13}[id], Vector3.ZERO, "cyan_light")

const SLOTS := {"head": ["hide_hood", "helmet", "cyan_helmet", "red_helmet"], "chest": ["hide_jerkin", "vest", "cyan_plate", "red_mail"], "hands": ["hide_gloves", "gauntlets", "cyan_gauntlets", "red_gauntlets"], "feet": ["hide_boots", "boots", "cyan_boots", "red_boots"]}

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	for slot in SLOTS:
		if SLOTS[slot].has(id):
			_armor(root, id, slot)
			return root
	if id.ends_with("bow"):
		_bow(root, id)
	elif id in ["stone_axe", "hatchet", "stone_pickaxe", "pickaxe", "stone_knife", "knife", "stone_spear", "spear", "stone_sword", "sword", "cyan_blade", "red_blade", "hammer", "fishing_rod"]:
		_tool(root, id)
	else:
		_goods(root, id)
	return root
