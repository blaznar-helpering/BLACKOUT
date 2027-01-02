extends Node3D
# Chapter 3 (tunnels up into the mountain) and Chapter 4 (the Colossus cave).

const TEXTURES := preload("res://scripts/textures.gd")
const DECOR := preload("res://scripts/decor.gd")
const SOUND := preload("res://scripts/sound.gd")
const COLOSSUS := preload("res://scripts/colossus.gd")
const FORM := preload("res://scripts/colossus_mesh.gd")

# x, floor height, z, half width, ceiling height
const PATH := [
	[0.0, 0.0, 8.0, 3.5, 5.0], [0.0, 0.0, -30.0, 3.5, 5.0], [16.0, 3.0, -68.0, 4.0, 5.5], [-6.0, 8.0, -112.0, 3.5, 5.0],
	[-10.0, 9.0, -140.0, 13.0, 10.0], [-8.0, 9.0, -158.0, 13.0, 10.0], [16.0, 14.0, -192.0, 3.5, 5.0], [24.0, 17.0, -224.0, 3.2, 4.5],
	[4.0, 19.0, -258.0, 15.0, 14.0], [0.0, 19.0, -282.0, 15.0, 14.0], [-18.0, 24.0, -318.0, 3.5, 5.0], [0.0, 28.0, -356.0, 4.5, 7.0],
	[0.0, 28.0, -384.0, 4.5, 7.0]]

var game: Node3D
var chapter := 3
var samples: Array = []
var rumble: AudioStreamPlayer
var boss: Node3D
var stone: Material

func build(owner_game: Node3D, chapter_number: int) -> void:
	game = owner_game
	chapter = chapter_number
	stone = game._material(Color(0.24, 0.22, 0.2), 0.0, 0.95, Color.BLACK, "rock")
	_build_environment()
	_build_rumble()
	if chapter == 3:
		await _build_tunnels()
	else:
		await _build_cave()

func _build_environment() -> void:
	var brightness := float(SaveManager.get_setting("brightness", 1.0))
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.004, 0.005, 0.008)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.4, 0.43, 0.5)
	environment.ambient_light_energy = (1.5 if chapter == 3 else 1.7) * brightness
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.03, 0.04, 0.055)
	environment.fog_density = 0.012 if chapter == 3 else 0.005
	environment.glow_enabled = SaveManager.get_graphics_preset() == "Ultra"
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

func _build_rumble() -> void:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var low := 0.0
	for i in range(int(rate * 2.5)):
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.012)
		var t := float(i) / rate
		var fade := minf(t * 8.0, 1.0) * (1.0 - t / 2.5)
		data.encode_s16(i * 2, int(clampf((low * 3.0 + sin(t * TAU * 38.0) * 0.4) * fade, -1.0, 1.0) * 24000.0))
	rumble = AudioStreamPlayer.new()
	rumble.stream = SOUND._wav(data, rate, false)
	add_child(rumble)

func quake(strength: float) -> void:
	if is_instance_valid(game.body_model):
		game.body_model.shake = strength
	rumble.play()
	if game.mobile_controls:
		Input.vibrate_handheld(int(strength * 500.0))

func _process(_delta: float) -> void:
	if game != null and is_instance_valid(game.objective_label):
		game.objective_label.text = objective_text()

# ---------- shared pieces ----------

func _solid(size: Vector3, pos: Vector3, material: Material, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation = rot
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	if material != null:
		var node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		node.mesh = mesh
		node.material_override = material
		body.add_child(node)
	add_child(body)

func _boulder(size: Vector3, pos: Vector3, seed_value: int, solid := true) -> void:
	var node := MeshInstance3D.new()
	node.mesh = DECOR.rock(size, seed_value)
	node.material_override = stone
	node.position = pos
	node.rotation.y = seed_value * 1.3
	add_child(node)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size * 0.75
		shape.shape = box
		body.add_child(shape)
		body.rotation.y = node.rotation.y
		add_child(body)

func _lamp(pos: Vector3, reach: float, energy: float, color := Color(0.85, 0.88, 0.95)) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.omni_range = reach
	light.light_energy = energy * float(SaveManager.get_setting("brightness", 1.0))
	light.light_color = color
	add_child(light)
	var bulb := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.25, 0.4, 0.25)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.mesh = mesh
	bulb.material_override = material
	bulb.position = pos
	add_child(bulb)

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
	var used := [false]
	area.body_entered.connect(func(body: Node3D) -> void:
		if body == game.player and not used[0]:
			used[0] = true
			action.call()
	)

func _photo(pos: Vector3, yaw: float, text: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	body.add_to_group("interactable")
	body.set_meta("interaction_text", text)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 0.6, 0.2)
	shape.shape = box
	body.add_child(shape)
	var sizes := [Vector3(0.6, 0.46, 0.03), Vector3(0.52, 0.34, 0.035), Vector3(0.18, 0.2, 0.04)]
	var colors := [Color(0.75, 0.73, 0.66), Color(0.14, 0.13, 0.11), Color(0.02, 0.02, 0.02)]
	for i in range(3):
		var node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = sizes[i]
		var material := StandardMaterial3D.new()
		material.albedo_color = colors[i]
		node.mesh = mesh
		node.material_override = material
		node.position.y = 0.03 if i > 0 else 0.0
		body.add_child(node)
	var label := Label3D.new()
	label.text = "PHOTOGRAPH [USE]"
	label.font_size = 24
	label.pixel_size = 0.004
	label.position.y = 0.42
	body.add_child(label)
	add_child(body)

# ---------- Chapter 3 ----------

func _sample_path() -> void:
	for k in range(PATH.size() - 1):
		var p0: Array = PATH[maxi(k - 1, 0)]
		var p1: Array = PATH[k]
		var p2: Array = PATH[k + 1]
		var p3: Array = PATH[mini(k + 2, PATH.size() - 1)]
		var length := Vector2(p2[0] - p1[0], p2[2] - p1[2]).length()
		var steps := maxi(2, int(length / 3.0))
		for s in range(steps):
			var t := float(s) / steps
			var pos := Vector3(p1[0], p1[1], p1[2]).cubic_interpolate(Vector3(p2[0], p2[1], p2[2]), Vector3(p0[0], p0[1], p0[2]), Vector3(p3[0], p3[1], p3[2]), t)
			pos.y = lerpf(p1[1], p2[1], t)
			samples.append([pos, lerpf(p1[3], p2[3], smoothstep(0.0, 1.0, t)), lerpf(p1[4], p2[4], smoothstep(0.0, 1.0, t))])
	var last: Array = PATH[PATH.size() - 1]
	samples.append([Vector3(last[0], last[1], last[2]), last[3], last[4]])

func point(index: int) -> Vector3:
	return samples[clampi(index, 0, samples.size() - 1)][0]

func _side(index: int) -> Vector3:
	var along := point(index + 1) - point(index - 1)
	along.y = 0.0
	return along.normalized().cross(Vector3.UP)

func _ring(index: int, noise: FastNoiseLite) -> Array:
	var base := point(index)
	var side := _side(index)
	var width: float = samples[index][1]
	var tall: float = samples[index][2]
	var ring: Array = []
	for i in range(7):
		ring.append(base + side * lerpf(-width, width, i / 6.0))
	for i in range(1, 16):
		var angle := PI * i / 16.0
		var p := base + side * cos(angle) * width + Vector3.UP * sin(angle) * tall
		var out := (p - base).normalized()
		p += out * (noise.get_noise_3d(p.x, p.y, p.z) + 0.35) * 2.2 * smoothstep(0.0, 0.5, sin(angle))
		ring.append(p)
	return ring

func _face(builder: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	# Keep every triangle front-facing towards the inside of the tunnel.
	if (c - a).cross(b - a).dot(inside - a) < 0.0:
		var swap := b
		b = c
		c = swap
	for p in [a, b, c]:
		builder.add_vertex(p)
		faces.append(p)

func _build_tunnels() -> void:
	_sample_path()
	var noise := FastNoiseLite.new()
	noise.seed = 23
	noise.frequency = 0.16
	var faces := PackedVector3Array()
	var chunk := 8
	for first in range(0, samples.size() - 1, chunk):
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_smooth_group(-1)
		for k in range(first, mini(first + chunk, samples.size() - 1)):
			var a := _ring(k, noise)
			var b := _ring(k + 1, noise)
			var inside := (point(k) + point(k + 1)) * 0.5 + Vector3.UP * 2.0
			for i in range(a.size()):
				var j := (i + 1) % a.size()
				_face(builder, faces, a[i], a[j], b[i], inside)
				_face(builder, faces, a[j], b[j], b[i], inside)
		builder.generate_normals()
		var node := MeshInstance3D.new()
		node.mesh = builder.commit()
		node.material_override = stone
		add_child(node)
		await get_tree().process_frame
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collision)
	add_child(body)
	var count := samples.size()
	# Both ends are closed with rock.
	_boulder(Vector3(12, 12, 4), point(0) + Vector3(0, 3, 3), 5, false)
	_solid(Vector3(12, 12, 0.5), point(0) + Vector3(0, 3, 1.2), null)
	_solid(Vector3(14, 14, 0.5), point(count - 1) + Vector3(0, 4, -1.0), stone)
	for k in range(3, count - 2, 9):
		var width: float = samples[k][1]
		var spot := point(k) + _side(k) * (width - 0.7) * (1.0 if k % 2 == 0 else -1.0)
		_solid(Vector3(0.18, 2.6, 0.18), spot + Vector3(0, 1.3, 0), game._material(Color(0.22, 0.15, 0.08), 0.0, 0.9, Color.BLACK, "bark"))
		_lamp(spot + Vector3(0, 2.8, 0), 20.0, 2.4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in range(4, count - 6, 3):
		var width: float = samples[k][1]
		var spot := point(k) + _side(k) * (width - 0.4) * (1.0 if rng.randf() < 0.5 else -1.0)
		_boulder(Vector3.ONE * rng.randf_range(0.5, 1.4), spot + Vector3(0, 0.2, 0), k, false)
	_build_clues()
	# Blades of cyanite shed along the way.
	for z in [-108.0, -152.0, -204.0, -268.0, -336.0]:
		var at := point(_nearest(float(z)))
		var shed := FORM.crystals(1.6, 0.25, 9, int(-float(z)))
		shed.position = at + Vector3(2.2, 0.15, 0)
		shed.rotation = Vector3(0.2, float(z), 1.45)
		add_child(shed)
	_trigger(point(count - 3) + Vector3(0, 2, 0), Vector3(10, 5, 5), func() -> void: game._advance_chapter(4, "The Colossus", "cave_entry"))
	_lamp(point(count - 1) + Vector3(0, 3.5, 1.0), 18.0, 2.2, Color(0.55, 0.8, 1.0))

func _nearest(z: float) -> int:
	var best := 0
	for i in range(samples.size()):
		if absf(point(i).z - z) < absf(point(best).z - z):
			best = i
	return best

func _wall_photo(z: float, side_sign: float, text: String) -> void:
	var k := _nearest(z)
	var width: float = samples[k][1]
	var inward := -_side(k) * side_sign
	var pos := point(k) + _side(k) * side_sign * (width - 0.35) + Vector3(0, 1.5, 0)
	_photo(pos, atan2(inward.x, inward.z), text)

func _gouges(z: float) -> void:
	var k := _nearest(z)
	var width: float = samples[k][1]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.015, 0.012, 0.01)
	var turn := atan2(_side(k).x, _side(k).z)
	for i in range(5):
		var node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 0.08, 5.0)
		node.mesh = mesh
		node.material_override = material
		node.position = point(k) + _side(k) * (width - 0.45) + Vector3(0, 2.2 + i * 0.42, 0)
		node.rotation = Vector3(0.45, turn + PI * 0.5, 0)
		add_child(node)

func _handprint(pos: Vector3, yaw: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.03, 0.025, 0.02)
	for i in range(6):
		var node := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.5 if i == 0 else 0.36
		mesh.bottom_radius = mesh.top_radius
		mesh.height = 0.03
		node.mesh = mesh
		node.material_override = material
		var angle := yaw + (i - 3.0) * 0.48
		node.position = pos if i == 0 else pos + Vector3(sin(angle), 0, -cos(angle)) * (2.5 if i < 5 else 2.0)
		add_child(node)

func _crushed(z: float) -> void:
	var k := _nearest(z)
	var metal: Material = game._material(Color(0.2, 0.24, 0.26), 0.5, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = k
	for i in range(14):
		var size := Vector3(rng.randf_range(0.5, 2.2), rng.randf_range(0.08, 0.6), rng.randf_range(0.4, 1.6))
		var pos := point(k) + Vector3(rng.randf_range(-6.0, 6.0), size.y * 0.4, rng.randf_range(-6.0, 6.0))
		_solid(size, pos, metal, Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))

func _build_clues() -> void:
	_wall_photo(-20.0, -1.0, "THE SAME TUNNEL, YEARS AGO. MEN IN WHITE COATS ARE SMILING AT THE CAMERA.")
	_wall_photo(-90.0, 1.0, "BLURRED. SOMETHING IN THE BACKGROUND IS TOO LARGE FOR THE FRAME.")
	_wall_photo(-210.0, -1.0, "A HAND, PHOTOGRAPHED NEXT TO A TRUCK. THE HAND IS BIGGER.")
	_wall_photo(-335.0, 1.0, "YOU, ASLEEP IN THE RECOVERY BAY. THE PICTURE WAS TAKEN FROM ABOVE.")
	_crushed(-148.0)
	_gouges(-105.0)
	_gouges(-200.0)
	_gouges(-340.0)
	_handprint(point(_nearest(-145.0)) + Vector3(5, 0.03, 4), 0.5)
	_handprint(point(_nearest(-270.0)) + Vector3(-6, 0.03, -3), -0.7)
	_trigger(point(_nearest(-55.0)) + Vector3(0, 2, 0), Vector3(12, 5, 4), func() -> void:
		quake(0.6)
		game._set_status_message("DUST POURS FROM THE CEILING. SOMETHING HEAVY MOVED ABOVE YOU"))
	_trigger(point(_nearest(-132.0)) + Vector3(0, 2, 0), Vector3(28, 6, 4), func() -> void:
		game._set_status_message("THIS EQUIPMENT WAS CRUSHED FROM ABOVE"))
	var chamber := point(_nearest(-274.0))
	var arm := _lurker(chamber + Vector3(-7, 0, -6))
	_trigger(point(_nearest(-244.0)) + Vector3(0, 2, 0), Vector3(32, 8, 4), func() -> void:
		quake(1.0)
		game._set_status_message("SOMETHING PULLS BACK INTO THE DARK")
		var tween := create_tween()
		tween.tween_interval(0.7)
		tween.tween_property(arm, "position", arm.position + Vector3(-9, 17, -8), 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(arm.queue_free))

# A single enormous arm, seen only as it leaves.
func _lurker(at: Vector3) -> Node3D:
	var arm := Node3D.new()
	arm.position = at
	add_child(arm)
	var skin: Material = COLOSSUS.skin()
	var joints := [Vector3(0, 0.8, 2.0), Vector3(-1.0, 5.0, -1.0), Vector3(-5.0, 12.0, -5.0)]
	for i in range(2):
		var from: Vector3 = joints[i]
		var to: Vector3 = joints[i + 1]
		var part := FORM.instance(arm, FORM.limb(from.distance_to(to), 0.8 + i * 0.4, 0.7 + i * 0.3, 0.35, 90 + i), skin, from)
		part.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	for i in range(5):
		var tip := Vector3((i - 2) * 0.75, 0.25, 4.6 - absf(i - 2) * 0.4)
		var from: Vector3 = joints[0]
		var finger := FORM.instance(arm, FORM.limb(from.distance_to(tip), 0.36, 0.16, 0.2, 70 + i), skin, from)
		finger.quaternion = Quaternion(Vector3.UP, (tip - from).normalized())
	return arm

# ---------- Chapter 4 ----------

const CAVE_RADIUS := 66.0

func _build_cave() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var ground: Material = game._material(Color(0.17, 0.15, 0.13), 0.0, 0.98, Color.BLACK, "ground")
	# Floor tiles, so each one gets its own set of lights.
	for x in range(-4, 4):
		for z in range(-4, 4):
			_solid(Vector3(20, 1, 20), Vector3(x * 20 + 10, -0.5, z * 20 + 10), ground)
	for i in range(34):
		var angle := TAU * i / 34.0
		var out := Vector3(sin(angle), 0, cos(angle))
		_boulder(Vector3(16, 30 + rng.randf_range(-4, 8), 12), out * (CAVE_RADIUS + 4.0) + Vector3(0, 12, 0), i + 100, false)
		_boulder(Vector3(18, 16, 20), out * (CAVE_RADIUS - 4.0) + Vector3(0, 34, 0), i + 200, false)
		_solid(Vector3(14, 30, 2), out * CAVE_RADIUS + Vector3(0, 15, 0), null, Vector3(0, angle, 0))
		if i % 6 == 5:
			await get_tree().process_frame
	for i in range(30):
		var angle := rng.randf() * TAU
		var reach := sqrt(rng.randf()) * 52.0
		_boulder(Vector3(rng.randf_range(8, 18), rng.randf_range(4, 14), rng.randf_range(8, 18)), Vector3(sin(angle) * reach, 44, cos(angle) * reach), i + 300, false)
	# Rock pillars to hide behind.
	for p in [Vector2(-18, 30), Vector2(20, 34), Vector2(-40, 12), Vector2(42, 8), Vector2(-44, -24), Vector2(44, -28), Vector2(-14, -46), Vector2(18, -44)]:
		_boulder(Vector3(4.5, 11, 4.5), Vector3(p.x, 4.5, p.y), int(p.x * 7 + p.y), true)
	for i in range(8):
		var angle := TAU * i / 8.0 + 0.2
		var spot := Vector3(sin(angle) * 40.0, 0, cos(angle) * 40.0)
		_solid(Vector3(0.25, 5.0, 0.25), spot + Vector3(0, 2.5, 0), game._material(Color(0.2, 0.22, 0.24), 0.4, 0.5))
		_lamp(spot + Vector3(0, 5.3, 0), 38.0, 3.0)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-55, 25, 0)
	fill.light_color = Color(0.55, 0.65, 0.85)
	fill.light_energy = 0.9
	add_child(fill)
	for i in range(22):
		var angle := TAU * i / 22.0 + 0.11
		var seam := FORM.crystals(rng.randf_range(2.0, 5.0), 0.5, 22, 500 + i)
		seam.position = Vector3(sin(angle), 0, cos(angle)) * (CAVE_RADIUS - 5.0) + Vector3(0, rng.randf_range(0.0, 9.0), 0)
		seam.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.9, 0.9))
		add_child(seam)
	var bone: Material = game._material(Color(0.55, 0.52, 0.42), 0.0, 0.8, Color.BLACK, "rock")
	var rib := FORM.limb(3.2, 0.2, 0.09, 0.1, 3)
	for i in range(60):
		var angle := rng.randf() * TAU
		var reach := rng.randf_range(38.0, 58.0)
		var node := FORM.instance(self, rib, bone, Vector3(sin(angle) * reach, 0.15, cos(angle) * reach))
		node.rotation = Vector3(PI * 0.5, rng.randf() * TAU, 0)
		node.scale = Vector3.ONE * rng.randf_range(0.4, 1.3)
	var metal: Material = game._material(Color(0.2, 0.24, 0.26), 0.5, 0.5)
	for i in range(18):
		var size := Vector3(rng.randf_range(0.5, 2.4), rng.randf_range(0.1, 0.5), rng.randf_range(0.4, 1.6))
		_solid(size, Vector3(rng.randf_range(-22.0, 22.0), size.y * 0.4, rng.randf_range(40.0, 52.0)), metal, Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
	_photo(Vector3(-5.0, 1.4, 55.0), 0.0, "A DRAWING: RED HEALS. SHOOT THE RED. CRUSH THE BLUE. THEN TAKE AWAY WHAT IT STANDS ON.")
	_solid(Vector3(1.4, 1.1, 1.0), Vector3(-5.0, 0.55, 54.4), game._material(Color(0.25, 0.17, 0.09), 0.0, 0.9, Color.BLACK, "bark"))
	boss = COLOSSUS.new()
	boss.position = Vector3(0, 0, -30)
	for at in [Vector3(-4.0, 0, 51.0), Vector3(-38.0, 0, 8.0), Vector3(38.0, 0, 8.0)]:
		_build_quiver(at)
	add_child(boss)
	boss.setup(game, self)

# A quiver that never runs out, so the fight can't get stuck.
func _build_quiver(at: Vector3) -> void:
	var box := StaticBody3D.new()
	box.position = at
	box.add_to_group("action")
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(0.8, 1.4, 0.8)
	shape.shape = solid
	shape.position.y = 0.7
	box.add_child(shape)
	var leather: Material = game._material(Color(0.28, 0.16, 0.08), 0.0, 0.8)
	game._add_box(box, "Case", Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0), leather)
	for i in range(6):
		game._add_box(box, "Shaft%d" % i, Vector3(0.04, 0.6, 0.04), Vector3((i % 3 - 1) * 0.13, 1.15, (i / 3) * 0.16 - 0.08), game._material(Color(0.7, 0.6, 0.4), 0.0, 0.8))
	var label := Label3D.new()
	label.text = "QUIVER [USE]"
	label.font_size = 40
	label.pixel_size = 0.006
	label.position.y = 1.8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	box.add_child(label)
	box.set_meta("action", func() -> void:
		var has_bow := false
		for id in ["bow", "longbow", "cyan_bow", "red_bow"]:
			has_bow = has_bow or game.backpack.count(id) > 0
		if not has_bow:
			game.backpack.add("bow", 1)
		if game.backpack.count("arrow") < 30:
			game.backpack.add("arrow", 30 - game.backpack.count("arrow"))
		game._set_status_message("QUIVER FILLED"))
	add_child(box)

func objective_text() -> String:
	if chapter == 3:
		return "OBJECTIVE  //  Climb the tunnels into the mountain"
	if boss != null and boss.state == "dead":
		return "CHAPTER 04 COMPLETE  //  TO BE CONTINUED"
	return "OBJECTIVE  //  Survive the Colossus"
