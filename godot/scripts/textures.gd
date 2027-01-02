extends RefCounted
# Surface textures and leaf cards generated in code, so there are no downloads or licences.

static var cache := {}

static func surface(kind: String) -> ImageTexture:
	if cache.has(kind):
		return cache[kind]
	var noise := FastNoiseLite.new()
	noise.seed = kind.hash()
	noise.fractal_octaves = 5
	noise.frequency = 0.025
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in range(256):
		for x in range(256):
			var value := 0.75 + noise.get_noise_2d(x, y) * 0.35 + rng.randf_range(-0.07, 0.07)
			if kind == "bark":
				value = 0.7 + noise.get_noise_2d(x * 5.0, y * 0.5) * 0.7
			elif kind == "panel":
				if x % 128 < 3 or y % 128 < 3:
					value *= 0.45
				elif (x % 128 - 12) * (x % 128 - 12) + (y % 128 - 12) * (y % 128 - 12) < 12:
					value *= 1.35
			elif kind == "wall":
				# Poured concrete: form seams, bolt holes and water stains.
				value = 0.78 + noise.get_noise_2d(x, y) * 0.22 + rng.randf_range(-0.04, 0.04)
				value -= maxf(0.0, noise.get_noise_2d(x * 6.0, y * 0.35)) * 0.4
				if y % 128 < 2 or x < 2:
					value *= 0.55
				elif (x % 128 - 20) * (x % 128 - 20) + (y % 128 - 20) * (y % 128 - 20) < 10:
					value *= 0.4
			elif kind == "plate":
				# Tread plate with raised dashes.
				value = 0.62 + noise.get_noise_2d(x * 2.0, y * 2.0) * 0.25 + rng.randf_range(-0.05, 0.05)
				var flip := (x / 32 + y / 32) % 2 == 0
				var u := x % 32 if flip else y % 32
				var v := y % 32 if flip else x % 32
				if u > 6 and u < 26 and v > 13 and v < 19:
					value *= 1.35
				if x % 128 < 2 or y % 128 < 2:
					value *= 0.4
			elif kind == "ground" and rng.randf() < 0.03:
				value *= 1.5
			elif kind == "rock":
				value = 0.75 + noise.get_noise_2d(x * 1.6, y * 1.6) * 0.6
				if absf(noise.get_noise_2d(y * 2.0, x * 2.0)) < 0.025:
					value *= 0.55
			value = clampf(value, 0.0, 1.0)
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	cache[kind] = ImageTexture.create_from_image(image)
	return cache[kind]

static func leaf() -> ImageTexture:
	if cache.has("leaf"):
		return cache["leaf"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.18, 0.3, 0.12, 0.0))
	for n in range(22):
		var center := Vector2(rng.randf_range(22, 106), rng.randf_range(22, 106))
		var axis := Vector2.RIGHT.rotated(rng.randf() * TAU)
		var shade := rng.randf_range(0.7, 1.25)
		for y in range(128):
			for x in range(128):
				var offset := Vector2(x, y) - center
				var along := offset.dot(axis) / 19.0
				var across := offset.dot(axis.orthogonal()) / 8.0
				if along * along + across * across < 1.0:
					var vein := 1.35 if absf(across) < 0.1 else 1.0
					image.set_pixel(x, y, Color(0.18 * shade * vein, 0.34 * shade * vein, 0.12 * shade, 1.0))
	image.generate_mipmaps()
	cache["leaf"] = ImageTexture.create_from_image(image)
	return cache["leaf"]

static func leaf_cluster(count: int, radius: float, card: float) -> MultiMeshInstance3D:
	var key := "cluster %d %.2f %.2f" % [count, radius, card]
	if not cache.has(key):
		var quad := QuadMesh.new()
		quad.size = Vector2(card, card)
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/leaves.gdshader")
		material.set_shader_parameter("leaf_tex", leaf())
		quad.material = material
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = quad
		multi.instance_count = count
		var rng := RandomNumberGenerator.new()
		rng.seed = count
		for i in range(count):
			var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var turn := Basis.from_euler(Vector3(rng.randf_range(-1.2, 1.2), rng.randf() * TAU, rng.randf_range(-1.2, 1.2)))
			multi.set_instance_transform(i, Transform3D(turn, dir * radius * sqrt(rng.randf())))
		cache[key] = multi
	var node := MultiMeshInstance3D.new()
	node.multimesh = cache[key]
	node.visibility_range_end = 75.0
	return node
