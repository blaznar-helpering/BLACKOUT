extends Node3D
# The Colossus: no legs, five pairs of arms, cyanite on the second pair,
# and a Goliath pair it stands and drags itself on.

const TEXTURES := preload("res://scripts/textures.gd")
const DECOR := preload("res://scripts/decor.gd")
const SPEED := 2.6
const STOP := 10.0

var game: Node3D
var level: Node3D
var health := 3
var awake := false
var body: Node3D
var arms: Array = []
var goliath: Array = []
var slam_wait := 5.0
var slam_time := -1.0
var slam_arm := 0
var slam_point := Vector3.ZERO
var shadow: MeshInstance3D
var stun := 0.0
var clock := 0.0
var drops: Array = []

static func skin() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.43, 0.37, 0.36)
	material.albedo_texture = TEXTURES.surface("rock")
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.3
	material.roughness = 0.8
	return material

static func _capsule(radius: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 + 1.0
	mesh.radial_segments = 10
	mesh.rings = 4
	node.mesh = mesh
	node.material_override = material
	return node

static func _place(node: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	var length := maxf(along.length(), 0.01)
	var y := along / length
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(x, y, x.cross(y)), (from + to) * 0.5)
	var mesh: CapsuleMesh = node.mesh
	mesh.height = length + mesh.radius * 1.4

static func segment(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node := _capsule(radius, material)
	parent.add_child(node)
	_place(node, from, to)
	return node

func _ball(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 18
	mesh.rings = 10
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	node.scale = size
	parent.add_child(node)
	return node

func _crystals(parent: Node3D, count: int, spread: float, seed_value: int) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.08, 0.22, 0.75)
	material.roughness = 0.15
	material.emission_enabled = true
	material.emission = Color(0.03, 0.12, 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(count):
		var node := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.42, rng.randf_range(0.8, 1.9), 0.42)
		node.mesh = mesh
		node.material_override = material
		var out := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		node.transform = Transform3D(Basis(Quaternion(Vector3.UP, out)), out * spread)
		parent.add_child(node)

# An arm is two segments and a hand, posed every frame with two-bone reach.
func _arm(shoulder: Vector3, upper: float, lower: float, radius: float, pole: Vector3, material: Material, crystals := false) -> Dictionary:
	var hand := Node3D.new()
	body.add_child(hand)
	_ball(hand, Vector3.ZERO, Vector3(radius * 1.35, radius * 0.75, radius * 1.5), material)
	for i in range(5):
		var x := (i - 2) * radius * 0.6
		segment(hand, Vector3(x * 0.6, 0, radius * 0.8), Vector3(x, -radius * 0.25, radius * (2.9 - absf(i - 2) * 0.25)), radius * 0.24, material)
	var arm := {
		"shoulder": shoulder, "upper": upper, "lower": lower, "pole": pole, "hand": hand,
		"a": _capsule(radius, material), "b": _capsule(radius * 0.82, material), "joint": Node3D.new(), "shards": []}
	body.add_child(arm["a"])
	body.add_child(arm["b"])
	body.add_child(arm["joint"])
	_ball(arm["joint"], Vector3.ZERO, Vector3.ONE * radius * 1.15, material)
	if crystals:
		var seed_value := int(absf(shoulder.x * 13.0 + shoulder.y))
		for i in range(2):
			var cluster := Node3D.new()
			body.add_child(cluster)
			_crystals(cluster, 16, radius * 0.9, seed_value + i)
			arm["shards"].append(cluster)
	return arm

func _reach(arm: Dictionary, target: Vector3) -> void:
	var shoulder: Vector3 = arm["shoulder"]
	var a: float = arm["upper"]
	var b: float = arm["lower"]
	var away := target - shoulder
	var distance := clampf(away.length(), absf(a - b) + 0.05, a + b - 0.05)
	var direction := away.normalized()
	var end := shoulder + direction * distance
	var along := (a * a - b * b + distance * distance) / (2.0 * distance)
	var pole: Vector3 = arm["pole"]
	var bend := (pole - direction * pole.dot(direction)).normalized()
	var elbow := shoulder + direction * along + bend * sqrt(maxf(a * a - along * along, 0.0))
	_place(arm["a"], shoulder, elbow)
	_place(arm["b"], elbow, end)
	arm["joint"].position = elbow
	var hand: Node3D = arm["hand"]
	hand.position = end
	var shards: Array = arm["shards"]
	if shards.size() == 2:
		shards[0].position = shoulder.lerp(elbow, 0.65)
		shards[1].position = elbow.lerp(end, 0.5)

func setup(owner_game: Node3D, owner_level: Node3D) -> void:
	game = owner_game
	level = owner_level
	var flesh := skin()
	var dark := skin()
	dark.albedo_color = Color(0.24, 0.19, 0.2)
	body = Node3D.new()
	add_child(body)
	# Torso, tapering to a hanging stump where legs would be.
	_ball(body, Vector3(0, 13.5, 0), Vector3(4.6, 4.2, 3.4), flesh)
	_ball(body, Vector3(0, 10.5, -0.2), Vector3(3.4, 3.8, 2.8), flesh)
	_ball(body, Vector3(0, 7.4, -0.6), Vector3(2.2, 2.8, 2.0), dark)
	_ball(body, Vector3(0, 17.6, 1.4), Vector3(1.7, 2.0, 1.7), flesh)
	_ball(body, Vector3(0, 16.7, 2.7), Vector3(1.0, 0.55, 0.6), dark)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.75, 0.85, 0.9)
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for x in [-0.6, 0.6]:
		_ball(body, Vector3(x, 18.0, 2.9), Vector3.ONE * 0.18, eye)
	for i in range(7):
		for side in [-1.0, 1.0]:
			segment(body, Vector3(side * 0.6, 14.8 - i * 0.8, 3.2 - i * 0.12), Vector3(side * (3.9 - i * 0.3), 14.2 - i * 0.85, 1.6), 0.16, dark)
	# Four pairs of ordinary arms; the second pair carries the cyanite.
	var heights := [15.4, 13.4, 11.4, 9.6]
	for pair in range(4):
		for side in [-1.0, 1.0]:
			var length := 5.6 - pair * 0.5
			var arm := _arm(Vector3(side * (3.9 - pair * 0.45), heights[pair], 0.5), length, length, 0.72 - pair * 0.06, Vector3(side, -0.2, -0.8), flesh, pair == 1)
			arm["rest"] = Vector3(side * (8.0 - pair * 0.5), heights[pair] - 4.0, 4.0)
			arms.append(arm)
	# The fifth pair: Goliath arms, planted on the ground.
	for side in [-1.0, 1.0]:
		var arm := _arm(Vector3(side * 4.0, 13.8, -0.4), 9.5, 10.5, 1.55, Vector3(side, 0.5, -0.5), dark)
		arm["rest"] = Vector3(side * 8.5, 1.2, 4.0)
		goliath.append(arm)
	var hard := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 3.2
	capsule.height = 14.0
	shape.shape = capsule
	shape.position.y = 7.0
	hard.add_child(shape)
	add_child(hard)
	shadow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.05
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0, 0, 0, 0.72)
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = shade
	shadow.mesh = disc
	shadow.top_level = true
	shadow.hide()
	add_child(shadow)
	_build_traps()
	_pose(0.0)

func _build_traps() -> void:
	var rock: Material = game._material(Color(0.3, 0.27, 0.24), 0.0, 0.95, Color.BLACK, "rock")
	var wood: Material = game._material(Color(0.4, 0.12, 0.08), 0.0, 0.8)
	# [where the rock hangs, where the detonator stands]
	for setup_points in [[Vector3(-22, 0, -8), Vector3(-31, 0, -8)], [Vector3(22, 0, -8), Vector3(31, 0, -8)], [Vector3(0, 0, 20), Vector3(0, 0, 29)]]:
		var under: Vector3 = setup_points[0]
		var post: Vector3 = setup_points[1]
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 3.4
		cone.bottom_radius = 0.2
		cone.height = 11.0
		cone.radial_segments = 8
		spike.mesh = cone
		spike.material_override = rock
		spike.position = under + Vector3(0, 31, 0)
		level.add_child(spike)
		var lamp := OmniLight3D.new()
		lamp.position = under + Vector3(0, 22, 0)
		lamp.light_color = Color(0.8, 0.88, 1.0)
		lamp.light_energy = 1.4
		lamp.omni_range = 14.0
		level.add_child(lamp)
		var box := StaticBody3D.new()
		box.position = post + Vector3(0, 0.7, 0)
		box.add_to_group("action")
		var drop := {"spike": spike, "under": under, "used": false, "post": box}
		box.set_meta("action", detonate.bind(drop))
		var shape := CollisionShape3D.new()
		var solid := BoxShape3D.new()
		solid.size = Vector3(1.0, 1.4, 1.0)
		shape.shape = solid
		box.add_child(shape)
		var mesh := MeshInstance3D.new()
		var crate := BoxMesh.new()
		crate.size = solid.size
		mesh.mesh = crate
		mesh.material_override = wood
		box.add_child(mesh)
		var label := Label3D.new()
		label.text = "DETONATOR [USE]"
		label.font_size = 40
		label.pixel_size = 0.006
		label.position.y = 1.2
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		box.add_child(label)
		level.add_child(box)
		drops.append(drop)

func detonate(drop: Dictionary) -> bool:
	if drop["used"] or health <= 0:
		return false
	var under: Vector3 = drop["under"]
	var gap := Vector2(position.x - under.x, position.z - under.z).length()
	if gap > 11.0:
		game._set_status_message("NOT YET. IT IS %d m FROM THE HANGING ROCK" % int(gap))
		return false
	drop["used"] = true
	awake = true
	stun = 4.0
	slam_time = -1.0
	shadow.hide()
	health -= 1
	var spike: MeshInstance3D = drop["spike"]
	var tween := create_tween()
	tween.tween_property(spike, "position", position + Vector3(0, 17, 0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		spike.queue_free()
		level.quake(1.0)
		if health <= 0:
			_fall()
		else:
			game._set_status_message("DIRECT HIT. %d MORE" % health))
	return true

func _fall() -> void:
	shadow.hide()
	SaveManager.set_world_flag("chapter_4_complete", true)
	game._set_status_message("THE COLOSSUS GOES STILL")
	var tween := create_tween()
	tween.tween_property(body, "position:y", -5.5, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(body, "rotation:x", 0.35, 3.0)
	tween.tween_callback(func() -> void:
		level.quake(1.0)
		game._set_status_message("CHAPTER 04 COMPLETE - TO BE CONTINUED"))

func _pose(delta: float) -> void:
	clock += delta
	body.position.y = sin(clock * 1.3) * 0.25 if health > 0 else body.position.y
	for i in range(arms.size()):
		var arm: Dictionary = arms[i]
		var rest: Vector3 = arm["rest"]
		var sway := Vector3(sin(clock * 1.1 + i), cos(clock * 0.9 + i * 2.0), sin(clock * 1.4 + i * 0.7))
		_reach(arm, rest + sway * (2.6 if stun > 0.0 else 1.1))
	for i in range(2):
		var arm: Dictionary = goliath[i]
		var rest: Vector3 = arm["rest"]
		# Alternating steps while it drags itself forward.
		var step := sin(clock * 2.2 + i * PI) if awake and stun <= 0.0 and health > 0 else 0.0
		var target := rest + Vector3(0, maxf(step, 0.0) * 2.4, step * 1.8)
		if slam_time >= 0.0 and slam_arm == i:
			var local := to_local(slam_point) + Vector3(0, 1.0, 0)
			var high := rest.lerp(local, 0.5) + Vector3(0, 13.0, 0)
			if slam_time < 1.3:
				target = rest.lerp(high, smoothstep(0.0, 1.0, slam_time / 1.3))
			elif slam_time < 1.55:
				target = high.lerp(local, (slam_time - 1.3) / 0.25)
			elif slam_time < 2.8:
				target = local
			else:
				target = local.lerp(rest, minf((slam_time - 2.8) / 0.7, 1.0))
		_reach(arm, target)

func _process(delta: float) -> void:
	if game == null or game.paused or game.survival_dead:
		return
	var player: CharacterBody3D = game.player
	var away := player.global_position - global_position
	away.y = 0.0
	if health > 0:
		if not awake and player.global_position.z < 34.0 and player.is_physics_processing():
			awake = true
			level.quake(1.0)
			game._set_status_message("IT HAS NO LEGS. IT DOES NOT NEED THEM")
		# Keep the player from walking inside the torso.
		if away.length() < 3.8:
			player.global_position += away.normalized() * (3.8 - away.length())
		if stun > 0.0:
			stun -= delta
		elif awake:
			rotation.y = lerp_angle(rotation.y, atan2(away.x, away.z), delta * 1.6)
			if slam_time < 0.0:
				if away.length() > STOP:
					position += away.normalized() * SPEED * delta
					var flat := Vector2(position.x, position.z).limit_length(46.0)
					position = Vector3(flat.x, 0.0, flat.y)
				slam_wait -= delta
				if slam_wait <= 0.0 and away.length() < 22.0:
					slam_time = 0.0
					slam_point = Vector3(player.global_position.x, 0.0, player.global_position.z)
					slam_arm = 0 if to_local(slam_point).x < 0.0 else 1
					shadow.position = slam_point + Vector3(0, 0.05, 0)
					shadow.show()
			else:
				var before := slam_time
				slam_time += delta
				if slam_time < 1.55:
					shadow.scale = Vector3.ONE * lerpf(1.0, 4.5, minf(slam_time / 1.5, 1.0))
				if before < 1.55 and slam_time >= 1.55:
					shadow.hide()
					level.quake(0.8)
					if Vector2(player.global_position.x - slam_point.x, player.global_position.z - slam_point.z).length() < 4.5:
						game._damage(28.0, "Crushed by the Colossus")
						game._set_status_message("THE HAND CAUGHT YOU  -28")
				if slam_time >= 3.5:
					slam_time = -1.0
					slam_wait = 2.0 + health * 0.6
	_pose(delta)
