extends RefCounted
# Extra visuals used only on the Ultra preset.

static func environment(env: Environment) -> void:
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.fog_enabled = true
	env.fog_light_color = Color(0.09, 0.12, 0.13)
	env.fog_density = 0.012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

static func forest(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var blade := PrismMesh.new()
	blade.size = Vector3(0.12, 0.45, 0.02)
	var grass := ShaderMaterial.new()
	grass.shader = preload("res://shaders/grass_sway.gdshader")
	blade.material = grass
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = blade
	multi.instance_count = 3500
	for i in range(multi.instance_count):
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(3.6, 9.0), 0.05, rng.randf_range(-280.0, 10.0))
		multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), pos))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	parent.add_child(node)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.13, 0.14, 0.13)
	var rock := SphereMesh.new()
	rock.radius = 0.5
	rock.height = 0.7
	rock.radial_segments = 7
	rock.rings = 4
	for i in range(60):
		var mesh := MeshInstance3D.new()
		mesh.mesh = rock
		mesh.material_override = stone
		var side := -1.0 if i % 2 == 0 else 1.0
		mesh.position = Vector3(side * rng.randf_range(6.5, 9.5), 0.1, rng.randf_range(-275.0, 5.0))
		mesh.scale = Vector3.ONE * rng.randf_range(0.5, 1.8)
		parent.add_child(mesh)

static func flashlight(camera: Camera3D) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.light_color = Color(0.9, 0.92, 1.0)
	light.light_energy = 1.8
	light.spot_range = 22.0
	light.spot_angle = 30.0
	light.visible = false
	camera.add_child(light)
	return light
