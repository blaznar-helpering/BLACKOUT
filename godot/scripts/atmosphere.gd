extends Node3D
# Light shafts, drifting particles and mist. One of these per chapter.

const SUN := Vector3(0.33, 0.42, -0.85)

var game: Node3D
var chapter := 1
var follow: Array[Node3D] = []
var flicker: Array = []
var rays: ColorRect
var clock := 0.0

func setup(owner_game: Node3D, chapter_number: int) -> void:
	game = owner_game
	chapter = chapter_number
	match chapter:
		1:
			_facility()
		2:
			_outdoors()
		3:
			_tunnels()
		_:
			_cave()

static func beam(parent: Node3D, top: Vector3, direction: Vector3, length: float, width: float, color: Color, power: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/beam.gdshader")
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("power", power)
	node.mesh = quad
	node.material_override = material
	var down := direction.normalized()
	var side := down.cross(Vector3.FORWARD if absf(down.z) < 0.9 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(side * width, -down * length, side.cross(-down).normalized()), top + down * length * 0.5)
	node.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 2, 4))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _motes(amount: int, box: Vector3, size: float, color: Color, fall: Vector3, speed: float, height: float) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = mesh
	particles.amount = amount
	particles.lifetime = 6.0
	particles.preprocess = 6.0
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = box
	particles.gravity = fall
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	particles.spread = 180.0
	particles.position.y = height
	add_child(particles)
	follow.append(particles)

func _mist(pos: Vector3, size: float, color: Color) -> void:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size * 0.28)
	var gradient := GradientTexture2D.new()
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(0.5, 0.02)
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, color)
	gradient.gradient.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var material := StandardMaterial3D.new()
	material.albedo_texture = gradient
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.proximity_fade_enabled = false
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.0
	material.distance_fade_max_distance = 12.0
	node.mesh = quad
	node.material_override = material
	node.position = pos
	node.visibility_range_end = 130.0
	add_child(node)

func _facility() -> void:
	_motes(110, Vector3(3.5, 1.8, 6.0), 0.012, Color(0.7, 0.75, 0.8, 0.6), Vector3(0, -0.01, 0), 0.06, 1.8)
	# Cold shafts under the ceiling lamps.
	var z := -7.0
	while z > -160.0:
		beam(self, Vector3(0, 4.6, z), Vector3(0.08, -1, 0.05), 4.6, 1.9, Color(0.65, 0.78, 0.95), 0.085)
		z -= 20.0
	# Lamps that stutter.
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for z2 in [-27.0, -67.0, -103.0, -139.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 3.6, float(z2) - 7.0)
		light.light_color = Color(0.75, 0.85, 1.0)
		light.omni_range = 9.0
		add_child(light)
		flicker.append([light, rng.randf() * 10.0])
	for spot in [Vector3(-3.6, 0.3, -33), Vector3(3.6, 0.3, -74), Vector3(-3.6, 0.3, -128)]:
		var steam := CPUParticles3D.new()
		var puff := SphereMesh.new()
		puff.radius = 0.09
		puff.height = 0.18
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.75, 0.8, 0.85, 0.1)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material = material
		steam.mesh = puff
		steam.amount = 26
		steam.lifetime = 1.8
		steam.direction = Vector3(-signf(spot.x), 0.8, 0)
		steam.spread = 14.0
		steam.initial_velocity_min = 0.7
		steam.initial_velocity_max = 1.4
		steam.gravity = Vector3(0, 0.3, 0)
		steam.scale_amount_max = 2.4
		steam.position = spot
		add_child(steam)

func _outdoors() -> void:
	_motes(90, Vector3(9.0, 2.5, 9.0), 0.022, Color(1.0, 0.95, 0.7, 0.75), Vector3(0, -0.02, 0), 0.25, 2.0)
	_motes(16, Vector3(14.0, 1.0, 14.0), 0.09, Color(0.45, 0.55, 0.15, 1.0), Vector3(0.25, -0.5, 0.1), 0.6, 6.0)
	var wilds: Node3D = game.wilds
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var quality := SaveManager.get_graphics_preset()
	# Sunbeams slanting down between the trees.
	var count := 60 if quality == "Battery Saver" else 260
	for i in range(count):
		var x := rng.randf_range(-390.0, 390.0)
		var z := rng.randf_range(-630.0, 20.0)
		if i < 40:
			x = rng.randf_range(-35.0, 45.0)
			z = rng.randf_range(-150.0, -8.0)
		var ground: float = wilds.height_at(x, z)
		var length := rng.randf_range(11.0, 17.0)
		beam(self, Vector3(x, ground, z) + SUN.normalized() * length, -SUN, length + 0.5, rng.randf_range(0.7, 2.4), Color(1.0, 0.85, 0.55), 0.17)
	# Mist lying on the river and the lake.
	var x := -390.0
	while x < 390.0:
		_mist(Vector3(x, 0.2, wilds.river_z(x) + rng.randf_range(-8.0, 8.0)), rng.randf_range(16.0, 28.0), Color(0.72, 0.8, 0.85, 0.2))
		x += 26.0
	for i in range(18):
		var angle := TAU * i / 18.0
		_mist(Vector3(-240.0 + cos(angle) * 55.0, 0.1, -440.0 + sin(angle) * 55.0), 24.0, Color(0.72, 0.8, 0.85, 0.18))
	if quality != "Battery Saver":
		var layer := CanvasLayer.new()
		layer.layer = 0
		add_child(layer)
		rays = ColorRect.new()
		rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/godrays.gdshader")
		material.set_shader_parameter("steps", 32 if quality == "Ultra" else 18)
		rays.material = material
		rays.hide()
		layer.add_child(rays)

func _tunnels() -> void:
	var levels: Node3D = game.levels
	_motes(90, Vector3(3.0, 2.0, 6.0), 0.014, Color(0.65, 0.65, 0.7, 0.55), Vector3(0, -0.03, 0), 0.08, 2.0)
	_motes(14, Vector3(3.0, 0.2, 7.0), 0.03, Color(0.55, 0.75, 0.9, 0.8), Vector3(0, -5.0, 0), 0.05, 4.2)
	# Daylight leaking through cracks overhead.
	var count: int = levels.samples.size()
	for k in range(7, count - 3, 11):
		var tall: float = levels.samples[k][2]
		var at: Vector3 = levels.point(k)
		beam(self, at + Vector3(0.6, tall + 0.5, 0), Vector3(-0.15, -1, 0.1), tall + 0.6, 1.3, Color(0.55, 0.72, 1.0), 0.16)

func _cave() -> void:
	_motes(160, Vector3(12.0, 5.0, 12.0), 0.03, Color(0.65, 0.7, 0.8, 0.55), Vector3(0, -0.08, 0), 0.15, 4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in range(10):
		var at := Vector3(rng.randf_range(-40.0, 40.0), 42.0, rng.randf_range(-45.0, 35.0))
		beam(self, at, Vector3(0.18, -1, 0.12), 44.0, rng.randf_range(2.5, 6.0), Color(0.55, 0.7, 1.0), 0.13)
	beam(self, Vector3(-3, 45, -34), Vector3(0.05, -1, 0), 45.0, 13.0, Color(0.6, 0.75, 1.0), 0.13)
	for i in range(12):
		var angle := TAU * i / 12.0
		_mist(Vector3(sin(angle) * 45.0, 1.4, cos(angle) * 45.0), 26.0, Color(0.3, 0.36, 0.48, 0.2))

func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game.player):
		return
	clock += delta
	var player: CharacterBody3D = game.player
	for node in follow:
		node.global_position.x = player.global_position.x
		node.global_position.z = player.global_position.z
		node.global_position.y = player.global_position.y + 2.0
	for entry in flicker:
		var light: OmniLight3D = entry[0]
		var phase: float = entry[1]
		var wave := sin(clock * 23.0 + phase) * sin(clock * 7.0 + phase * 2.0) * sin(clock * 1.3 + phase)
		light.light_energy = 0.05 if wave > 0.25 else 0.55
	if rays != null:
		var camera: Camera3D = player.camera
		var sky: ShaderMaterial = game.sky_material
		var night: float = float(sky.get_meta("night", 0.0))
		var facing := -camera.global_transform.basis.z.dot(-SUN.normalized()) * -1.0
		facing = (-camera.global_transform.basis.z).dot(SUN.normalized())
		var power := smoothstep(0.35, 0.8, facing) * (1.0 - night)
		rays.visible = power > 0.01
		if rays.visible:
			var on_screen := camera.unproject_position(camera.global_position + SUN.normalized() * 100.0)
			var material: ShaderMaterial = rays.material
			material.set_shader_parameter("sun_pos", on_screen / get_viewport().get_visible_rect().size)
			material.set_shader_parameter("strength", power)
