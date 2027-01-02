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

static func flashlight(camera: Camera3D) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.light_color = Color(0.9, 0.92, 1.0)
	light.light_energy = 1.8
	light.spot_range = 22.0
	light.spot_angle = 30.0
	light.visible = false
	camera.add_child(light)
	return light
