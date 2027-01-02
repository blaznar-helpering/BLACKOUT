extends Node3D
# Chapter 2: the wilds. About 800 x 700 metres with hills, a river, a lake and Colossus Mountain.

const TEXTURES := preload("res://scripts/textures.gd")
const DECOR := preload("res://scripts/decor.gd")

const X_MIN := -400.0
const X_MAX := 400.0
const Z_MIN := -642.0
const Z_MAX := 40.0
const GRID_X := -432.0
const GRID_Z := -704.0
const STEP := 4.0
const NX := 217
const NZ := 201
const CELL := 56.0
const WATER_Y := -1.1
const LAKE := Vector2(-240, -440)
const LAKE_R := 75.0
const RANGER := Vector2(250, -170)
const TRUCK := Vector2(-270, -120)
const RUINS := Vector2(235, -480)
const DOOR := Vector2(0, -642)
const POND := Vector2(-6, -28)
const CORE_NAMES := ["core_a", "core_b", "core_c"]

var game: Node3D
var preset := "Balanced"
var heights := PackedFloat32Array()
var trails: Array = []
var cores := {}
var hud_clock := 0.0
var underwater: ColorRect
var mountain_material: ShaderMaterial

static func river_z(x: float) -> float:
	return -290.0 + sin(x / 85.0) * 34.0 + sin(x / 37.0) * 8.0

func build(owner_game: Node3D) -> void:
	game = owner_game
	preset = SaveManager.get_graphics_preset()
	trails = [
		[Vector2(0, 8), Vector2(22, -120)], [Vector2(22, -120), Vector2(-12, -285)], [Vector2(-12, -285), Vector2(12, -470)],
		[Vector2(12, -470), DOOR], [Vector2(22, -120), RANGER], [Vector2(22, -120), TRUCK],
		[Vector2(-4, -370), Vector2(-165, -430)], [Vector2(12, -470), RUINS]]
	_build_heights()
	await _build_terrain()
	_build_water()
	_build_boundary()
	await _build_vegetation()
	await get_tree().process_frame
	_build_mountain()
	_build_perimeter()
	_build_ranger_station()
	_build_truck()
	_build_ruins()
	_build_cores()
	var door := Area3D.new()
	door.position = Vector3(DOOR.x, height_at(DOOR.x, DOOR.y) + 1.5, DOOR.y + 4.0)
	door.collision_layer = 0
	var door_shape := CollisionShape3D.new()
	var door_box := BoxShape3D.new()
	door_box.size = Vector3(6.0, 4.0, 5.0)
	door_shape.shape = door_box
	door.add_child(door_shape)
	add_child(door)
	door.body_entered.connect(_on_door)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	underwater = ColorRect.new()
	underwater.color = Color(0.02, 0.14, 0.17, 0.55)
	underwater.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	underwater.mouse_filter = Control.MOUSE_FILTER_IGNORE
	underwater.hide()
	layer.add_child(underwater)

# ---------- terrain ----------

func _trail_distance(p: Vector2) -> float:
	var best := 1000.0
	for segment in trails:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	return best

func _build_heights() -> void:
	var hills := FastNoiseLite.new()
	hills.seed = 91
	hills.frequency = 0.007
	var bumps := FastNoiseLite.new()
	bumps.seed = 17
	bumps.frequency = 0.05
	heights.resize(NX * NZ)
	var flats := [[Vector2.ZERO, 24.0], [RANGER, 20.0], [TRUCK, 18.0], [RUINS, 34.0], [DOOR, 34.0], [POND, 12.0]]
	for j in range(NZ):
		for i in range(NX):
			var x := GRID_X + i * STEP
			var z := GRID_Z + j * STEP
			var p := Vector2(x, z)
			var h := hills.get_noise_2d(x, z) * 13.0 + bumps.get_noise_2d(x, z) * 0.7
			h *= lerpf(0.3, 1.0, smoothstep(3.0, 22.0, _trail_distance(p)))
			for flat in flats:
				var center: Vector2 = flat[0]
				var radius: float = flat[1]
				h *= smoothstep(radius, radius * 2.0, p.distance_to(center))
			var edge := minf(minf(x - X_MIN, X_MAX - x), Z_MAX - z)
			h += (1.0 - smoothstep(-20.0, 30.0, edge)) * 16.0
			h = lerpf(-2.4, h, smoothstep(6.0, 26.0, absf(z - river_z(x))))
			h = lerpf(-4.4, h, smoothstep(LAKE_R * 0.45, LAKE_R + 16.0, p.distance_to(LAKE)))
			heights[j * NX + i] = h

func height_at(x: float, z: float) -> float:
	var fx := clampf((x - GRID_X) / STEP, 0.0, NX - 1.001)
	var fz := clampf((z - GRID_Z) / STEP, 0.0, NZ - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var h10 := heights[j * NX + i + 1]
	var h01 := heights[(j + 1) * NX + i]
	if u + v <= 1.0:
		var h00 := heights[j * NX + i]
		return h00 + (h10 - h00) * u + (h01 - h00) * v
	var h11 := heights[(j + 1) * NX + i + 1]
	return h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)

func _ground_color(x: float, z: float, h: float, slope: float, tint: float) -> Color:
	var color := Color(0.085, 0.16, 0.06).lerp(Color(0.17, 0.19, 0.08), clampf(tint * 1.6 + 0.4, 0.0, 1.0))
	color = color.lerp(Color(0.2, 0.2, 0.19), smoothstep(0.35, 0.7, slope))
	color = color.lerp(Color(0.25, 0.2, 0.13), 1.0 - smoothstep(1.5, 4.5, _trail_distance(Vector2(x, z))))
	return color.lerp(Color(0.17, 0.15, 0.11), 1.0 - smoothstep(-1.2, -0.3, h))

func _build_terrain() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/terrain.gdshader")
	material.set_shader_parameter("detail_tex", TEXTURES.surface("ground"))
	var tint := FastNoiseLite.new()
	tint.seed = 4
	tint.frequency = 0.02
	var size := 24
	for cz in range(0, NZ - 1, size):
		for cx in range(0, NX - 1, size):
			var wide := mini(size, NX - 1 - cx)
			var deep := mini(size, NZ - 1 - cz)
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var colors := PackedColorArray()
			var indices := PackedInt32Array()
			for j in range(deep + 1):
				for i in range(wide + 1):
					var x := GRID_X + (cx + i) * STEP
					var z := GRID_Z + (cz + j) * STEP
					var h := heights[(cz + j) * NX + cx + i]
					var normal := Vector3(height_at(x - STEP, z) - height_at(x + STEP, z), STEP * 2.0, height_at(x, z - STEP) - height_at(x, z + STEP)).normalized()
					points.append(Vector3(x, h, z))
					normals.append(normal)
					colors.append(_ground_color(x, z, h, 1.0 - normal.y, tint.get_noise_2d(x, z)))
			for j in range(deep):
				for i in range(wide):
					var a := j * (wide + 1) + i
					var b := a + wide + 1
					indices.append_array([a, a + 1, b, a + 1, b + 1, b])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = points
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = material
			add_child(node)
		await get_tree().process_frame
	var shape := HeightMapShape3D.new()
	shape.map_width = NX
	shape.map_depth = NZ
	var data := PackedFloat32Array()
	data.resize(NX * NZ)
	for k in range(NX * NZ):
		data[k] = heights[k] / STEP
	shape.map_data = data
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.scale = Vector3.ONE * STEP
	var body := StaticBody3D.new()
	body.position = Vector3(GRID_X + (NX - 1) * STEP * 0.5, 0.0, GRID_Z + (NZ - 1) * STEP * 0.5)
	body.add_child(collision)
	add_child(body)

func _build_water() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/water.gdshader")
	var lake := PlaneMesh.new()
	lake.size = Vector2.ONE * (LAKE_R * 2.0 + 20.0)
	var node := MeshInstance3D.new()
	node.mesh = lake
	node.material_override = material
	node.position = Vector3(LAKE.x, WATER_Y, LAKE.y)
	add_child(node)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := X_MIN - 20.0
	while x < X_MAX + 20.0:
		var a := Vector3(x, WATER_Y, river_z(x) - 20.0)
		var b := Vector3(x + 10.0, WATER_Y, river_z(x + 10.0) - 20.0)
		for point in [a, b, a + Vector3(0, 0, 40), b, b + Vector3(0, 0, 40), a + Vector3(0, 0, 40)]:
			builder.set_normal(Vector3.UP)
			builder.add_vertex(point)
		x += 10.0
	var river := MeshInstance3D.new()
	river.mesh = builder.commit()
	river.material_override = material
	add_child(river)

# ---------- helpers ----------

func _flat(color: Color, kind := "", glow := Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	if kind != "":
		material.albedo_texture = TEXTURES.surface(kind)
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.45
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
	return material

func _block(size: Vector3, pos: Vector3, material: Material, solid := true, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.rotation = rot
	add_child(node)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		body.position = pos
		body.rotation = rot
		add_child(body)
	return node

func _wall(size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child(body)

func _note(pos: Vector3, title: String, text: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_to_group("interactable")
	body.set_meta("interaction_text", text)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 0.6, 0.6)
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var paper := BoxMesh.new()
	paper.size = Vector3(0.34, 0.02, 0.46)
	mesh.mesh = paper
	mesh.material_override = _flat(Color(0.7, 0.68, 0.6))
	body.add_child(mesh)
	var label := Label3D.new()
	label.text = title + "\n[USE]"
	label.font_size = 24
	label.pixel_size = 0.004
	label.position.y = 0.45
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(label)
	add_child(body)

# ---------- vegetation ----------

func _append(target: ArrayMesh, parts: Array, material: Material) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		var mesh: Mesh = part[0]
		var where: Transform3D = part[1]
		builder.append_from(mesh, 0, where)
	builder.commit(target)
	target.surface_set_material(target.get_surface_count() - 1, material)

func _cone(bottom: float, top: float, height: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh

func _leaf_material(tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/leaves.gdshader")
	material.set_shader_parameter("leaf_tex", TEXTURES.leaf())
	material.set_shader_parameter("tint", tint)
	return material

# Returns [near pine, far pine, near broadleaf, far broadleaf].
func _tree_meshes() -> Array:
	var bark := _flat(Color(0.28, 0.2, 0.13), "bark")
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var cards := 60 if preset == "Battery Saver" else (150 if preset == "Ultra" else 100)
	var card := QuadMesh.new()
	card.size = Vector2.ONE * (1.25 if preset == "Battery Saver" else 1.0)
	var pine := ArrayMesh.new()
	_append(pine, [[_cone(0.34, 0.08, 8.0, 7), Transform3D(Basis(), Vector3(0, 4.0, 0))]], bark)
	var needles: Array = []
	for i in range(cards):
		var t := float(i) / cards
		var angle := i * 2.4
		var reach := lerpf(2.4, 0.25, t) * rng.randf_range(0.55, 1.0)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-1.35, -0.7), angle, rng.randf_range(-0.4, 0.4)))
		needles.append([card, Transform3D(turn, Vector3(sin(angle) * reach, 2.4 + t * 6.6, cos(angle) * reach))])
	_append(pine, needles, _leaf_material(Color(0.55, 0.8, 0.75)))
	var broad := ArrayMesh.new()
	_append(broad, [[_cone(0.4, 0.18, 5.0, 7), Transform3D(Basis(), Vector3(0, 2.5, 0))]], bark)
	var leaves: Array = []
	for i in range(cards):
		var dir := Vector3(rng.randfn(), rng.randfn() * 0.7, rng.randfn()).normalized()
		var turn := Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf_range(-1.2, 1.2)))
		leaves.append([card, Transform3D(turn.scaled(Vector3.ONE * 1.35), Vector3(0, 5.6, 0) + dir * 2.5 * sqrt(rng.randf()))])
	_append(broad, leaves, _leaf_material(Color(1.0, 1.0, 0.85)))
	var pine_far := ArrayMesh.new()
	_append(pine_far, [
		[_cone(2.3, 0.4, 3.8, 6), Transform3D(Basis(), Vector3(0, 3.6, 0))],
		[_cone(1.5, 0.0, 4.2, 6), Transform3D(Basis(), Vector3(0, 7.0, 0))]], _flat(Color(0.07, 0.15, 0.09)))
	_append(pine_far, [[_cone(0.34, 0.2, 2.2, 5), Transform3D(Basis(), Vector3(0, 1.1, 0))]], bark)
	var broad_far := ArrayMesh.new()
	var blob := SphereMesh.new()
	blob.radius = 2.4
	blob.height = 3.8
	blob.radial_segments = 7
	blob.rings = 3
	_append(broad_far, [[blob, Transform3D(Basis(), Vector3(0, 5.6, 0))]], _flat(Color(0.12, 0.2, 0.08)))
	_append(broad_far, [[_cone(0.4, 0.18, 5.0, 5), Transform3D(Basis(), Vector3(0, 2.5, 0))]], bark)
	return [pine, pine_far, broad, broad_far]

func _scatter(mesh: Mesh, center: Vector3, places: Array, begin: float, end: float, shadows := false) -> void:
	if places.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in range(places.size()):
		var where: Transform3D = places[i]
		where.origin -= center
		multi.set_instance_transform(i, where)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.position = center
	node.visibility_range_begin = begin
	node.visibility_range_end = end
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _open_ground(p: Vector2, trail_gap: float) -> bool:
	if p.length() < 16.0 or p.distance_to(POND) < 9.0 or p.distance_to(LAKE) < LAKE_R + 4.0:
		return false
	if p.distance_to(RANGER) < 16.0 or p.distance_to(TRUCK) < 14.0 or p.distance_to(RUINS) < 30.0 or p.distance_to(DOOR) < 26.0:
		return false
	if absf(p.y - river_z(p.x)) < 16.0:
		return false
	return _trail_distance(p) > trail_gap

func _spot(rng: RandomNumberGenerator, x: float, z: float, low: float, high: float, sink := 0.15) -> Transform3D:
	var size := rng.randf_range(low, high)
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, height_at(x, z) - sink, z))

func _build_vegetation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var meshes := _tree_meshes()
	var near: float = {"Battery Saver": 50.0, "Balanced": 62.0, "High": 72.0, "Ultra": 85.0}.get(preset, 62.0)
	var far: float = {"Battery Saver": 200.0, "Balanced": 300.0, "High": 380.0, "Ultra": 480.0}.get(preset, 300.0)
	var density := FastNoiseLite.new()
	density.seed = 8
	density.frequency = 0.012
	var grass := ArrayMesh.new()
	var blade := PrismMesh.new()
	blade.size = Vector3(0.11, 0.5, 0.01)
	var grass_material := ShaderMaterial.new()
	grass_material.shader = preload("res://shaders/grass_sway.gdshader")
	var tuft: Array = []
	for i in range(5):
		var angle := i * 2.4
		tuft.append([blade, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), angle, 0)), Vector3(cos(angle) * 0.16, 0.22, sin(angle) * 0.16))])
	_append(grass, tuft, grass_material)
	var fern := ArrayMesh.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 0.6
	var fronds: Array = []
	for i in range(18):
		var dir := Vector3(rng.randfn(), absf(rng.randfn()), rng.randfn()).normalized()
		fronds.append([card, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, 0)), dir * 0.55)])
	_append(fern, fronds, _leaf_material(Color(0.85, 1.0, 0.8)))
	var boulders: Array[ArrayMesh] = []
	var stone := _flat(Color(0.27, 0.28, 0.26), "rock")
	for i in range(4):
		var boulder := DECOR.rock(Vector3(2.4 + i * 0.5, 1.6 + i * 0.3, 2.2), 40 + i)
		boulder.surface_set_material(0, stone)
		boulders.append(boulder)
	var grass_count := 90 if preset == "Battery Saver" else (420 if preset == "Ultra" else 240)
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.4
	trunk_shape.height = 5.0
	var built := 0
	var cz := Z_MIN
	while cz < Z_MAX:
		var cx := X_MIN
		while cx < X_MAX:
			var center := Vector3(cx + CELL * 0.5, 0.0, cz + CELL * 0.5)
			center.y = height_at(center.x, center.z)
			var pines: Array = []
			var broads: Array = []
			var body := StaticBody3D.new()
			# Trunks get their own body so they can be punched for timber.
			var trunks := StaticBody3D.new()
			trunks.add_to_group("tree")
			var gx := 0.0
			while gx < CELL:
				var gz := 0.0
				while gz < CELL:
					var x := cx + gx + rng.randf_range(1.0, 9.0)
					var z := cz + gz + rng.randf_range(1.0, 9.0)
					gz += 11.2
					if x > X_MAX or z > Z_MAX - 30.0 or z < Z_MIN + 3.0 or density.get_noise_2d(x, z) < -0.18 or not _open_ground(Vector2(x, z), 5.5):
						continue
					var where := _spot(rng, x, z, 0.8, 1.35)
					if rng.randf() < 0.65:
						pines.append(where)
					else:
						broads.append(where)
					var shape := CollisionShape3D.new()
					shape.shape = trunk_shape
					shape.position = where.origin + Vector3(0, 2.4, 0)
					trunks.add_child(shape)
				gx += 11.2
			add_child(body)
			add_child(trunks)
			_scatter(meshes[0], center, pines, 0.0, near, true)
			_scatter(meshes[1], center, pines, near, far)
			_scatter(meshes[2], center, broads, 0.0, near, true)
			_scatter(meshes[3], center, broads, near, far)
			var tufts: Array = []
			for i in range(grass_count):
				var x := cx + rng.randf() * CELL
				var z := cz + rng.randf() * CELL
				var h := height_at(x, z)
				if h > -0.8 and _trail_distance(Vector2(x, z)) > 2.5:
					tufts.append(_spot(rng, x, z, 0.7, 1.5, 0.03))
			_scatter(grass, center, tufts, 0.0, near - 8.0)
			var ferns: Array = []
			for i in range(22):
				var x := cx + rng.randf() * CELL
				var z := cz + rng.randf() * CELL
				if _open_ground(Vector2(x, z), 3.0):
					ferns.append(_spot(rng, x, z, 0.5, 1.3, 0.1))
			_scatter(fern, center, ferns, 0.0, near)
			for kind in range(boulders.size()):
				var x := cx + rng.randf() * CELL
				var z := cz + rng.randf() * CELL
				if not _open_ground(Vector2(x, z), 6.0):
					continue
				var where := _spot(rng, x, z, 0.5, 1.8, 0.0)
				_scatter(boulders[kind], center, [where], 0.0, far * 0.7)
				var shape := CollisionShape3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 1.15 * where.basis.get_scale().x
				shape.shape = ball
				shape.position = where.origin
				body.add_child(shape)
			built += 1
			if built % 5 == 0:
				await get_tree().process_frame
			cx += CELL
		cz += CELL

# ---------- landmarks ----------

func _build_boundary() -> void:
	var stone := _flat(Color(0.2, 0.21, 0.2), "rock")
	var cliffs: Array[ArrayMesh] = []
	for i in range(4):
		cliffs.append(DECOR.rock(Vector3(30.0, 22.0 + i * 5.0, 30.0), 70 + i))
	var places: Array = []
	var z := Z_MIN
	while z < Z_MAX + 20.0:
		places.append(Vector2(X_MIN - 14.0, z))
		places.append(Vector2(X_MAX + 14.0, z))
		z += 24.0
	var x := X_MIN
	while x < X_MAX + 10.0:
		places.append(Vector2(x, Z_MAX + 14.0))
		if absf(x) > 150.0:
			places.append(Vector2(x, Z_MIN - 16.0))
		x += 24.0
	for i in range(places.size()):
		var p: Vector2 = places[i]
		var node := MeshInstance3D.new()
		node.mesh = cliffs[i % 4]
		node.material_override = stone
		node.position = Vector3(p.x, height_at(p.x, p.y) + 5.0, p.y)
		node.rotation.y = i * 0.7
		add_child(node)
	var depth := Z_MAX - Z_MIN
	_wall(Vector3(1.0, 80.0, depth), Vector3(X_MIN, 20.0, (Z_MIN + Z_MAX) * 0.5))
	_wall(Vector3(1.0, 80.0, depth), Vector3(X_MAX, 20.0, (Z_MIN + Z_MAX) * 0.5))
	_wall(Vector3(X_MAX - X_MIN, 80.0, 1.0), Vector3(0, 20.0, Z_MAX))
	_wall(Vector3(X_MAX - X_MIN, 80.0, 1.0), Vector3(0, 20.0, Z_MIN - 3.0))

func _build_mountain() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var radius := 270.0
	var center := Vector3(0.0, 0.0, Z_MIN - radius - 5.0)
	var around := 128
	var rings := 44
	var grid: Array[Vector3] = []
	for r in range(rings + 1):
		var t := float(r) / rings
		for a in range(around):
			var angle := TAU * a / around
			var out := Vector3(sin(angle), 0.0, cos(angle))
			var reach := radius * (1.0 - t)
			var p := center + out * reach
			var rough := noise.get_noise_3d(p.x, t * 260.0, p.z)
			# The slope stays smooth around the hill door so nothing pokes through it.
			var calm := smoothstep(30.0, 120.0, Vector2(p.x, p.z).distance_to(DOOR))
			reach *= 1.0 + rough * 0.5 * calm * smoothstep(0.02, 0.15, t)
			p = center + out * reach
			p.y = -6.0 + 250.0 * pow(t, 0.72) + rough * 45.0 * calm * minf(t * 5.0, 1.0)
			grid.append(p)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(-1)
	for r in range(rings):
		for a in range(around):
			var i := r * around + a
			var j := r * around + (a + 1) % around
			for index in [i, i + around, j, j, i + around, j + around]:
				var p := grid[index]
				var tone := noise.get_noise_3d(p.x * 3.0, p.y * 6.0, p.z * 3.0) * 0.1
				var color := Color(0.2 + tone, 0.21 + tone, 0.21 + tone)
				if p.y < 26.0:
					color = color.lerp(Color(0.1, 0.15, 0.08), 0.5)
				if p.y + tone * 300.0 > 165.0:
					color = Color(0.72, 0.76, 0.8)
				builder.set_color(color)
				builder.add_vertex(p)
	builder.generate_normals()
	mountain_material = ShaderMaterial.new()
	mountain_material.shader = preload("res://shaders/mountain.gdshader")
	mountain_material.set_shader_parameter("detail_tex", TEXTURES.surface("rock"))
	var node := MeshInstance3D.new()
	node.mesh = builder.commit()
	node.material_override = mountain_material
	add_child(node)
	# The hill door at the foot of the mountain.
	var stone := _flat(Color(0.24, 0.25, 0.24), "rock")
	var steel := _flat(Color(0.12, 0.15, 0.17), "panel")
	var y := height_at(DOOR.x, DOOR.y)
	for side in [-1.0, 1.0]:
		_block(Vector3(3.2, 10.0, 4.0), Vector3(side * 4.4, y + 4.5, DOOR.y - 1.0), stone)
		_block(Vector3(2.7, 7.2, 0.5), Vector3(side * 1.4, y + 3.5, DOOR.y - 1.2), steel)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * 3.0, y + 5.5, DOOR.y + 2.0)
		lamp.light_color = Color(0.65, 0.85, 0.95)
		lamp.light_energy = 2.0
		lamp.omni_range = 14.0
		add_child(lamp)
	_block(Vector3(13.0, 3.0, 4.5), Vector3(0, y + 9.0, DOOR.y - 1.0), stone)
	for i in range(3):
		_block(Vector3(0.9, 0.9, 0.2), Vector3(-1.4 + i * 1.4, y + 4.0, DOOR.y - 0.85), _flat(Color(0.03, 0.04, 0.04)), false)
	var label := Label3D.new()
	label.text = "SEALED - THREE CORE SOCKETS"
	label.font_size = 64
	label.pixel_size = 0.007
	label.position = Vector3(0, y + 6.4, DOOR.y - 0.7)
	add_child(label)

func _build_perimeter() -> void:
	var concrete := _flat(Color(0.3, 0.32, 0.33), "panel")
	var dark := _flat(Color(0.09, 0.1, 0.11), "panel")
	_block(Vector3(70.0, 7.0, 1.0), Vector3(0, 3.0, 13.0), concrete)
	_block(Vector3(5.0, 5.0, 0.3), Vector3(0, 2.4, 12.4), dark, false)
	for i in range(-5, 6):
		_block(Vector3(0.8, 7.8, 1.6), Vector3(i * 7.0, 3.2, 13.0), dark, false)

func _build_ranger_station() -> void:
	var y := height_at(RANGER.x, RANGER.y)
	var wood := _flat(Color(0.33, 0.22, 0.13), "bark")
	var roof := _flat(Color(0.13, 0.15, 0.13), "rock")
	var base := Vector3(RANGER.x, y, RANGER.y)
	_block(Vector3(9.0, 0.16, 8.0), base + Vector3(0, 0.03, 0), wood)
	_block(Vector3(9.0, 3.2, 0.25), base + Vector3(0, 1.6, -4.0), wood)
	for side in [-1.0, 1.0]:
		_block(Vector3(0.25, 3.2, 8.0), base + Vector3(side * 4.5, 1.6, 0), wood)
		_block(Vector3(3.5, 3.2, 0.25), base + Vector3(side * 2.75, 1.6, 4.0), wood)
		_block(Vector3(5.3, 0.2, 9.2), base + Vector3(side * 2.35, 3.8, 0), roof, false, Vector3(0, 0, -side * 0.42))
	_block(Vector3(2.4, 0.9, 1.1), base + Vector3(-2.4, 0.5, -3.1), wood)
	_block(Vector3(1.0, 0.4, 2.2), base + Vector3(3.5, 0.35, -2.2), roof)
	_note(base + Vector3(-1.7, 1.1, -3.0), "RANGER LOG", "'THE DOOR IN THE MOUNTAIN TAKES A POWER CORE. SOMEONE SPLIT IT IN THREE ON PURPOSE.'")
	# Fire lookout tower, a landmark visible over the trees.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_block(Vector3(0.35, 16.0, 0.35), base + Vector3(9.0 + sx * 2.0, 8.0, sz * 2.0), wood)
	_block(Vector3(5.6, 0.3, 5.6), base + Vector3(9.0, 16.0, 0), wood, false)
	_block(Vector3(4.2, 2.4, 4.2), base + Vector3(9.0, 17.4, 0), wood, false)
	_block(Vector3(6.0, 0.3, 6.0), base + Vector3(9.0, 18.8, 0), roof, false)

func _wheel(pos: Vector3, tilt: float) -> void:
	var mesh := _cone(0.7, 0.7, 0.45, 10)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _flat(Color(0.02, 0.02, 0.02))
	node.position = pos
	node.rotation = Vector3(tilt, 0, PI * 0.5)
	add_child(node)

func _build_truck() -> void:
	var y := height_at(TRUCK.x, TRUCK.y)
	var base := Vector3(TRUCK.x, y, TRUCK.y)
	var paint := _flat(Color(0.2, 0.25, 0.3), "rock")
	var cargo := _flat(Color(0.35, 0.33, 0.28), "panel")
	var glass := _flat(Color(0.02, 0.03, 0.04))
	_block(Vector3(2.8, 3.0, 7.5), base + Vector3(0, 2.0, -3.6), cargo, true, Vector3(0, 0.12, 0.09))
	_block(Vector3(2.7, 2.4, 2.6), base + Vector3(0.6, 1.6, 2.0), paint, true, Vector3(0, -0.22, -0.06))
	_block(Vector3(2.4, 0.9, 0.08), base + Vector3(0.9, 2.2, 3.33), glass, false, Vector3(0, -0.22, -0.06))
	for z in [-6.0, -4.4, 0.0, 2.6]:
		for side in [-1.0, 1.0]:
			_wheel(base + Vector3(side * 1.35, 0.55, z), side * 0.1)
	# A small car, crushed against the cab.
	var red := _flat(Color(0.28, 0.06, 0.05), "rock")
	_block(Vector3(1.9, 0.8, 3.6), base + Vector3(3.4, 0.7, 4.6), red, true, Vector3(0, 0.9, 0.06))
	_block(Vector3(1.7, 0.6, 1.6), base + Vector3(3.5, 1.35, 4.8), red, false, Vector3(0.1, 0.9, 0.22))
	var bag := _flat(Color(0.42, 0.3, 0.17), "bark")
	for i in range(3):
		_block(Vector3(0.45, 0.5, 0.35), base + Vector3(3.0 + i * 0.7, 0.24, 7.0 - i * 0.3), bag, false, Vector3(i * 0.5, i * 1.3, i * 0.4))
	_note(base + Vector3(3.2, 0.2, 7.8), "RECEIPT", "A GROCERY RECEIPT, DATED LATE AT NIGHT. THE LIST LOOKS LIKE YOUR HANDWRITING.")

func _build_ruins() -> void:
	var stone := _flat(Color(0.3, 0.31, 0.27), "rock")
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var base := Vector3(RUINS.x, height_at(RUINS.x, RUINS.y), RUINS.y)
	for i in range(34):
		var side := i % 4
		var along := -18.0 + float(i / 4) * 4.6
		var p := Vector3(along, 0, -18.0 if side == 0 else 18.0) if side < 2 else Vector3(-20.0 if side == 2 else 20.0, 0, along)
		if absf(along) < 3.0:
			continue
		var tall := rng.randf_range(1.0, 5.5)
		var size := Vector3(4.2, tall, 0.9) if side < 2 else Vector3(0.9, tall, 4.2)
		_block(size, base + p + Vector3(0, tall * 0.5 - 0.1, 0), stone)
	for i in range(8):
		var tall := rng.randf_range(2.0, 8.0)
		_block(Vector3(1.1, tall, 1.1), base + Vector3(-9.0 + (i % 2) * 18.0, tall * 0.5, -10.0 + (i / 2) * 6.5), stone)
		_block(Vector3(1.0, 0.9, 2.4), base + Vector3(rng.randf_range(-8.0, 8.0), 0.4, rng.randf_range(-12.0, 12.0)), stone, true, Vector3(0, rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
	_note(base + Vector3(0, 1.0, 0), "CARVING", "TEN ARMS ARE CARVED INTO THE STONE. NO LEGS.")

func _build_cores() -> void:
	var spots := [
		Vector3(RANGER.x - 3.0, 0, RANGER.y - 2.9),
		Vector3(LAKE.x, 0, LAKE.y),
		Vector3(TRUCK.x + 3.4, 0, TRUCK.y + 1.0)]
	var inventory: Dictionary = SaveManager.current_save.get("inventory", {})
	for i in range(3):
		var id: String = CORE_NAMES[i]
		if int(inventory.get(id, 0)) > 0:
			continue
		var pos: Vector3 = spots[i]
		pos.y = height_at(pos.x, pos.z) + (1.45 if i == 0 else 0.7)
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		var shape := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.8
		shape.shape = sphere
		area.add_child(shape)
		var shell := MeshInstance3D.new()
		shell.mesh = _cone(0.17, 0.17, 0.5, 10)
		shell.material_override = _flat(Color(0.3, 0.34, 0.36), "panel")
		area.add_child(shell)
		var band := MeshInstance3D.new()
		band.mesh = _cone(0.185, 0.185, 0.12, 10)
		band.material_override = _flat(Color(0.05, 0.4, 0.45), "", Color(0.05, 0.5, 0.55))
		area.add_child(band)
		var light := OmniLight3D.new()
		light.light_color = Color(0.4, 0.85, 0.9)
		light.light_energy = 1.2
		light.omni_range = 6.0
		area.add_child(light)
		add_child(area)
		cores[id] = area
		area.body_entered.connect(_on_core.bind(id))

func _on_door(body: Node3D) -> void:
	if body != game.player:
		return
	if core_count() < 3:
		game._set_status_message("THE DOOR HAS NO POWER. CORE PARTS %d/3" % core_count())
		return
	SaveManager.set_world_flag("chapter_2_complete", true)
	game._advance_chapter(3, "The Tunnels", "tunnel_mouth")

func _on_core(body: Node3D, id: String) -> void:
	if body != game.player or not cores.has(id):
		return
	var area: Area3D = cores[id]
	cores.erase(id)
	area.queue_free()
	SaveManager.set_inventory_item(id, 1)
	game._set_status_message("POWER CORE PART FOUND  (%d/3)" % core_count())

func core_count() -> int:
	var inventory: Dictionary = SaveManager.current_save.get("inventory", {})
	var total := 0
	for id in CORE_NAMES:
		total += mini(int(inventory.get(id, 0)), 1)
	return total

func _heading(target: Vector3) -> String:
	var player: CharacterBody3D = game.player
	var local := player.global_transform.basis.inverse() * (target - player.global_position)
	var angle := atan2(local.x, -local.z)
	var names := ["ahead", "ahead right", "right", "behind right", "behind", "behind left", "left", "ahead left"]
	return "%d m %s" % [int(Vector2(local.x, local.z).length()), names[posmod(roundi(angle / (PI / 4.0)), 8)]]

func objective_text() -> String:
	var total := core_count()
	if total >= 3:
		return "OBJECTIVE  //  Power the hill door: %s" % _heading(Vector3(DOOR.x, 0, DOOR.y))
	var best := Vector3.ZERO
	var distance := INF
	for id in cores:
		var area: Area3D = cores[id]
		var away := area.position.distance_to(game.player.global_position)
		if away < distance:
			distance = away
			best = area.position
	return "OBJECTIVE  //  Power core %d/3  -  signal %s" % [total, _heading(best)]

func _process(delta: float) -> void:
	if game == null or underwater == null or not is_instance_valid(game.player):
		return
	var camera: Camera3D = game.player.camera
	var eye := camera.global_position
	var wet := Vector2(eye.x, eye.z).distance_to(LAKE) < LAKE_R + 8.0 or absf(eye.z - river_z(eye.x)) < 20.0
	underwater.visible = wet and eye.y < WATER_Y
	hud_clock -= delta
	if hud_clock > 0.0:
		return
	hud_clock = 0.3
	game.objective_label.text = objective_text()
	var sky_material: ShaderMaterial = game.sky_material
	var night: float = float(sky_material.get_meta("night", 0.0))
	mountain_material.set_shader_parameter("night", night)
	var environment: Environment = game.night_environment
	environment.fog_light_color = Color(0.52, 0.55, 0.55).lerp(Color(0.025, 0.035, 0.055), night)
