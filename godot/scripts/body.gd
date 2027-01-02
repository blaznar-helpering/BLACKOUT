extends Node3D
# First-person body: lab coat, belt, jointed legs, boots, sleeves and hands with fingers.

const HAND_L := preload("res://assets/hands/Hand_Nails_low_L.gltf")
const HAND_R := preload("res://assets/hands/Hand_Nails_low_R.gltf")

var player: CharacterBody3D
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var arms: Array[Node3D] = []
var walk := 0.0
var swing := 0.0
var was_on_floor := true
var thud: AudioStreamPlayer
var footstep: AudioStreamPlayer
var step_sounds := {}
var last_take := -1
var last_stride := 0
var hands: Array[Skeleton3D] = []
var curl := [0.25, 0.25]
var clip := ""
var clip_time := 0.0
var idle_time := 0.0
var shake := 0.0
var holding := ""
var tool_root: Node3D
var armor_parts: Array[Node3D] = []
var left_punch := false
var clock := 0.0
var land := 0.0

const CLIPS := {"swing": 0.55, "mine": 0.7, "jab": 0.42, "slash": 0.4, "punch": 0.38, "grab": 0.6, "eat": 1.1, "craft": 1.2, "heal": 1.3, "hurt": 0.4, "equip": 0.35, "cast": 0.8, "check": 2.2, "draw": 0.55, "chop": 0.62, "backhand": 0.42, "thrust": 0.46, "heavy": 0.8, "surge": 0.9}

func _ready() -> void:
	player = get_parent() as CharacterBody3D
	var coat := _mat(Color(0.62, 0.64, 0.63), 0.85)
	var shirt := _mat(Color(0.12, 0.2, 0.24), 0.9)
	var trousers := _mat(Color(0.07, 0.08, 0.11), 0.95)
	var leather := _mat(Color(0.09, 0.055, 0.035), 0.55)
	var sole := _mat(Color(0.015, 0.015, 0.015), 1.0)
	var skin := _mat(Color(0.56, 0.37, 0.25), 0.7)
	var metal := _mat(Color(0.5, 0.45, 0.3), 0.3)
	var hand_skin := _mat(Color(0.72, 0.68, 0.66), 0.8)
	hand_skin.albedo_texture = preload("res://assets/hands/skin.png")
	hand_skin.normal_enabled = true
	hand_skin.normal_texture = preload("res://assets/hands/hands_normal.png")
	# Torso sits behind the eyes so looking down shows the coat and legs, not a slab.
	_capsule(self, 0.13, 0.55, Vector3(-0.07, 1.04, 0.3), coat)
	_capsule(self, 0.13, 0.55, Vector3(0.07, 1.04, 0.3), coat)
	_box(self, Vector3(0.07, 0.42, 0.04), Vector3(0, 1.06, 0.17), shirt)
	_box(self, Vector3(0.3, 0.05, 0.18), Vector3(0, 0.85, 0.22), leather)
	_box(self, Vector3(0.06, 0.045, 0.02), Vector3(0, 0.85, 0.125), metal)
	for i in range(3):
		_ball(self, 0.012, Vector3(-0.05, 0.96 + i * 0.1, 0.155), metal)
	for value in [-1.0, 1.0]:
		var side: float = value
		_box(self, Vector3(0.12, 0.32, 0.03), Vector3(side * 0.14, 0.72, 0.3), coat)
		var hip := _joint(self, Vector3(side * 0.11, 0.83, 0.16))
		_capsule(hip, 0.082, 0.46, Vector3(0, -0.2, 0), trousers)
		var knee := _joint(hip, Vector3(0, -0.4, 0))
		_capsule(knee, 0.066, 0.44, Vector3(0, -0.19, 0), trousers)
		_capsule(knee, 0.074, 0.18, Vector3(0, -0.33, 0), leather)
		var toe := _capsule(knee, 0.062, 0.24, Vector3(0, -0.37, -0.06), leather)
		toe.rotation.x = PI * 0.5
		_box(knee, Vector3(0.13, 0.03, 0.27), Vector3(0, -0.42, -0.05), sole)
		hips.append(hip)
		knees.append(knee)
		var arm := _joint(player.get_node("Camera3D") as Node3D, Vector3(side * 0.31, -0.33, -0.44))
		arm.rotation = Vector3(0.3, side * 0.24, 0.0)
		_tube(arm, 0.036, 0.062, 0.36, Vector3(0, 0, 0.2), coat)
		_tube(arm, 0.035, 0.038, 0.035, Vector3(0, 0, 0.012), shirt)
		var hand: Node3D = (HAND_L if side < 0.0 else HAND_R).instantiate()
		# The model's fingers point forward; roll it so the palm faces down and inward.
		hand.rotation.z = side * deg_to_rad(72.0)
		hand.position = Vector3(0, 0, 0.0)
		arm.add_child(hand)
		_apply_skin(hand, hand_skin)
		arms.append(arm)
		var found := hand.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			hands.append(found[0] as Skeleton3D)
	thud = AudioStreamPlayer.new()
	thud.stream = _thud_sound()
	add_child(thud)
	footstep = AudioStreamPlayer.new()
	add_child(footstep)
	tool_root = Node3D.new()
	tool_root.position = Vector3(-0.015, -0.005, -0.085)
	arms[1].add_child(tool_root)
	dress(SaveManager.current_save.get("world_flags", {}).get("worn", []))
	curl_hands()

func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	return material

func _apply_skin(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_apply_skin(child, material)

func _tube(parent: Node3D, front: float, back: float, length: float, pos: Vector3, material: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = back
	shape.bottom_radius = front
	shape.height = length
	var mesh := _mesh(parent, shape, pos, material)
	mesh.rotation.x = PI * 0.5

func _joint(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node

func _mesh(parent: Node3D, shape: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent, shape, pos, material)

func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	return _mesh(parent, shape, pos, material)

func _ball(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	return _mesh(parent, shape, pos, material)

func _thud_sound() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(4410)
	for i in range(2205):
		var t := float(i) / 22050.0
		data.encode_s16(i * 2, int(sin(t * TAU * 70.0) * exp(-t * 40.0) * 24000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav

func play(name: String) -> void:
	clip = name
	clip_time = 0.0
	idle_time = 0.0

# The animation for "use", picked from whatever is in the right hand.
func use_animation(empty_target: bool) -> void:
	match holding:
		"hatchet", "hammer":
			play("swing")
		"pickaxe":
			play("mine")
		"spear":
			play("jab")
		"knife":
			play("slash")
		"fishing_rod":
			play("cast")
		"bow", "longbow", "cyan_bow", "red_bow":
			play("draw")
		"cyan_blade", "red_blade":
			play("slash")
		_:
			if empty_target:
				left_punch = not left_punch
				play("punch")
			else:
				play("grab")

const MODELS := preload("res://scripts/models.gd")
const ITEMS := preload("res://scripts/items.gd")
var combo := 0

# Plays the swing for what is held and returns how long until it lands.
func attack(id: String) -> float:
	var moves: Array = ["punch"]
	var tint := Color(0, 0, 0, 0)
	match id:
		"stone_axe", "hatchet":
			moves = ["chop", "backhand"]
		"stone_pickaxe", "pickaxe":
			moves = ["mine"]
		"hammer":
			moves = ["heavy"]
		"stone_knife", "knife":
			moves = ["slash", "backhand", "thrust"]
		"stone_spear", "spear":
			moves = ["jab"]
		"stone_sword", "sword", "cyan_blade", "red_blade":
			moves = ["slash", "backhand", "chop"]
			tint = Color(0.9, 0.95, 1.0, 0.35)
			if id == "cyan_blade":
				tint = Color(0.15, 0.6, 1.0, 0.8)
			elif id == "red_blade":
				tint = Color(1.0, 0.1, 0.12, 0.8)
		"fishing_rod":
			moves = ["cast"]
	combo += 1
	var move: String = moves[combo % moves.size()]
	if move == "punch":
		left_punch = not left_punch
	play(move)
	var delay: float = float(CLIPS[move]) * (0.5 if move in ["chop", "mine", "heavy"] else 0.38)
	if tint.a > 0.0:
		get_tree().create_timer(delay * 0.7, false).timeout.connect(_trail.bind(tint, move))
	return delay

# A fading arc left behind by a blade.
func _trail(tint: Color, move: String) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(17):
		var t := i / 16.0
		var angle := lerpf(-0.2, 2.6, t)
		for radius in [0.42, 0.42 + 0.13 * sin(t * PI)]:
			builder.set_color(Color(tint.r, tint.g, tint.b, tint.a * sin(t * PI)))
			builder.add_vertex(Vector3(cos(angle) * radius, sin(angle) * radius * 0.6, 0))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arc := MeshInstance3D.new()
	arc.mesh = builder.commit()
	arc.material_override = material
	arc.position = Vector3(0.05, -0.2, -0.75)
	arc.rotation.z = {"slash": 0.35, "backhand": 2.5, "chop": -0.9}.get(move, 0.35)
	player.get_node("Camera3D").add_child(arc)
	var fade := arc.create_tween()
	fade.tween_property(arc, "rotation:z", arc.rotation.z + (-0.7 if move == "backhand" else 0.7), 0.18)
	fade.parallel().tween_property(material, "albedo_color:a", 0.0, 0.2)
	fade.tween_callback(arc.queue_free)

func hold(id: String) -> void:
	if id == holding or tool_root == null:
		return
	holding = id
	for child in tool_root.get_children():
		child.queue_free()
	if id != "":
		var tool := MODELS.build(id)
		tool.rotation.x = -0.35
		if ITEMS.is_kind(id, "spear"):
			tool.rotation.x = -1.25
		elif id == "fishing_rod":
			tool.rotation.x = -0.9
		elif ITEMS.BOWS.has(id):
			tool.rotation = Vector3(0.0, 0.0, 0.35)
		elif ITEMS.category(id) != "tool":
			tool.queue_free()
			return
		tool_root.add_child(tool)
	play("equip")

func _rod(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius * 0.85
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 8
	return _mesh(parent, shape, pos, material)

func _tube_cone(parent: Node3D, radius: float, length: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.0
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 6
	return _mesh(parent, shape, pos, material)

# Armor shows on the body as it is put on.
func dress(list: Array) -> void:
	for part in armor_parts:
		part.queue_free()
	armor_parts.clear()
	# Each worn piece takes the colour of its tier; ore pieces carry glowing trim.
	for id in list:
		var colors := MODELS.tier(str(id))
		var ore := str(id).begins_with("cyan_") or str(id).begins_with("red_")
		match ITEMS.slot(str(id)):
			"chest":
				_part(self, Vector3(0.38, 0.36, 0.08), Vector3(0, 1.09, 0.17), colors[0])
				for i in range(3):
					_part(self, Vector3(0.3 - i * 0.02, 0.06, 0.03), Vector3(0, 0.98 + i * 0.09, 0.12), colors[1])
				for x in [-0.22, 0.22]:
					_part(self, Vector3(0.13, 0.08, 0.15), Vector3(x, 1.28, 0.2), colors[1])
				if ore:
					_part(self, Vector3(0.07, 0.09, 0.03), Vector3(0, 1.2, 0.11), colors[2])
			"hands":
				for arm in arms:
					var guard := _rod(arm, 0.064, 0.18, Vector3(0, 0, 0.15), MODELS.mat(colors[0]))
					guard.rotation.x = PI * 0.5
					armor_parts.append(guard)
					_part(arm, Vector3(0.075, 0.025, 0.15), Vector3(0, 0.064, 0.14), colors[1])
					_part(arm, Vector3(0.018, 0.018, 0.16), Vector3(0, 0.08, 0.14), colors[2])
			"feet":
				for knee in knees:
					_part(knee, Vector3(0.17, 0.13, 0.25), Vector3(0, -0.36, -0.04), colors[0])
					_part(knee, Vector3(0.18, 0.04, 0.16), Vector3(0, -0.27, 0.01), colors[1])

func _part(parent: Node3D, size: Vector3, pos: Vector3, material: String) -> void:
	armor_parts.append(_box(parent, size, pos, MODELS.mat(material)))

func curl_hands() -> void:
	for h in range(hands.size()):
		var skeleton := hands[h]
		var mirror := -1.0 if h == 0 else 1.0
		var amount: float = curl[h]
		for i in range(skeleton.get_bone_count()):
			var bone := skeleton.get_bone_name(i)
			if bone.contains("Tip") or bone.contains("Metacarpal") or bone.contains("Wrist") or bone.contains("Palm"):
				continue
			var angle := amount * (0.5 if bone.begins_with("Thumb") else 1.25)
			var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(i, rest * Quaternion(Vector3(0, 0, 1), angle * mirror))

func _surface() -> String:
	var chapter := int(SaveManager.current_save.get("chapter", 1))
	var at := player.global_position
	if chapter == 1:
		# The loading end and the airlock are steel plate.
		return "metal" if at.z < -150.0 else "concrete"
	if chapter == 2:
		return "water" if at.y < -0.85 else "grass"
	return "gravel"

func _footfall(volume: float) -> void:
	var surface := _surface()
	if not step_sounds.has(surface):
		step_sounds[surface] = preload("res://scripts/sound.gd").steps(surface)
	var takes: Array = step_sounds[surface]
	var take := randi() % takes.size()
	if take == last_take:
		take = (take + 1) % takes.size()
	last_take = take
	footstep.stream = takes[take]
	footstep.volume_db = volume
	footstep.pitch_scale = randf_range(0.93, 1.07)
	footstep.play()

# Goes 0 -> 1 -> 0 between the two times.
func _pulse(t: float, start: float, end: float) -> float:
	return sin(clampf((t - start) / (end - start), 0.0, 1.0) * PI)

func _physics_process(delta: float) -> void:
	clock += delta
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var grounded := player.is_on_floor()
	if grounded and speed > 0.4:
		walk += delta * speed * 2.0
		idle_time = 0.0
	else:
		idle_time += delta
	var amount := minf(speed / 4.0, 1.0)
	var sprint := clampf((speed - 4.6) / 2.0, 0.0, 1.0)
	var stride := int(walk / PI)
	if stride != last_stride and grounded and speed > 0.4:
		last_stride = stride
		_footfall(-7.0 + sprint * 5.0)
	var step := sin(walk) * amount
	if grounded and not was_on_floor:
		thud.play()
		_footfall(0.0)
		land = 1.0
	was_on_floor = grounded
	land = maxf(0.0, land - delta * 3.5)
	# Standing still long enough, check the wrist or flex the fingers.
	if clip == "" and idle_time > 9.0 and holding == "":
		play("check")
	var t := 0.0
	if clip != "":
		clip_time += delta
		t = clip_time / float(CLIPS[clip])
		if t >= 1.0:
			clip = ""
			t = 0.0
	var pos := [Vector3(-0.31, -0.33, -0.44), Vector3(0.31, -0.33, -0.44)]
	var rot := [Vector3(0.3, -0.24, 0.0), Vector3(0.3, 0.24, 0.0)]
	var grip := [0.22, 0.22]
	var breathe := sin(clock * 1.7) * 0.008
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		pos[i] += Vector3(0, breathe - land * 0.07, 0)
		# Walking sway, then a pumping run.
		pos[i] += Vector3(cos(walk) * 0.012 * amount, absf(step) * 0.018, -step * side * lerpf(0.035, 0.15, sprint))
		pos[i] += Vector3(-side * 0.04, 0.02, 0.06) * sprint
		rot[i] += Vector3(step * side * 0.45 * sprint, 0, 0)
		grip[i] += 0.65 * sprint
		if not grounded:
			pos[i] += Vector3(side * 0.08, 0.09, -0.02)
			rot[i] += Vector3(0.35, 0, side * 0.3)
			grip[i] = 0.05
	if holding != "":
		pos[1] += Vector3(-0.04, 0.03, 0.02)
		rot[1] += Vector3(0.1, -0.1, -0.35)
		grip[1] = 1.0
	match clip:
		"swing", "mine":
			var lift := _pulse(t, 0.0, 0.75)
			var strike := _pulse(t, 0.42, 1.0)
			rot[1] += Vector3(lift * 1.0 - strike * 1.5, lift * 0.2, 0)
			pos[1] += Vector3(-strike * 0.12, lift * 0.17 - strike * 0.08, -strike * 0.14)
			if clip == "mine":
				pos[0] += Vector3(0.2, lift * 0.14 - strike * 0.1, -0.05) * maxf(lift, strike)
				rot[0].x += lift * 0.8 - strike * 1.1
				grip[0] = 0.9
		"jab":
			var pull := _pulse(t, 0.0, 0.45)
			var thrust := _pulse(t, 0.25, 1.0)
			pos[1] += Vector3(-thrust * 0.16, thrust * 0.05, pull * 0.14 - thrust * 0.32)
			rot[1].x -= thrust * 0.25
		"slash":
			var sweep := smoothstep(0.15, 0.7, t)
			var out := _pulse(t, 0.0, 1.0)
			pos[1] += Vector3(lerpf(0.12, -0.45, sweep) * out, out * 0.08, -out * 0.1)
			rot[1] += Vector3(0, lerpf(-0.6, 1.1, sweep) * out, -out * 0.9)
		"punch":
			var i := 0 if left_punch else 1
			var hit := _pulse(t, 0.0, 1.0)
			pos[i] += Vector3((0.2 if i == 0 else -0.2) * hit, hit * 0.11, -hit * 0.28)
			grip[i] = 1.15
		"grab":
			var reach := _pulse(t, 0.0, 1.0)
			pos[1] += Vector3(-reach * 0.17, reach * 0.08, -reach * 0.3)
			rot[1] += Vector3(-reach * 0.4, 0, reach * 0.4)
			grip[1] = lerpf(0.0, 1.0, smoothstep(0.35, 0.65, t))
		"eat":
			var up := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.8, 1.0, t))
			pos[1] = pos[1].lerp(Vector3(0.07, -0.17 + sin(clock * 14.0) * 0.012, -0.24), up)
			rot[1] += Vector3(0.9, 0.5, 0) * up
			grip[1] = maxf(grip[1], 0.75 * up)
		"craft":
			var join := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				var tap := sin(clock * 16.0 + i * PI) * 0.045 * join
				pos[i] = pos[i].lerp(Vector3(side * 0.12, -0.25, -0.46), join) + Vector3(0, tap, 0)
				grip[i] = lerpf(grip[i], 0.6 + tap * 6.0, join)
		"heal":
			var up := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))
			pos[0] = pos[0].lerp(Vector3(-0.08, -0.24, -0.42), up)
			rot[0] += Vector3(0.2, -0.9, 0) * up
			pos[1] = pos[1].lerp(Vector3(0.02 + cos(clock * 11.0) * 0.08, -0.22 + sin(clock * 11.0) * 0.05, -0.42), up)
			grip[0] = maxf(grip[0], 0.9 * up)
		"hurt":
			var flinch := _pulse(t, 0.0, 1.0)
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				pos[i] += Vector3(-side * 0.1, 0.13, 0.05) * flinch
				rot[i].x += 0.7 * flinch
				grip[i] = 0.05
		"draw":
			var up := _pulse(t, 0.0, 1.0)
			var loose := smoothstep(0.55, 0.65, t)
			pos[1] = pos[1].lerp(Vector3(0.1, -0.2, -0.55), up)
			rot[1].z += 0.35 * up
			pos[0] = pos[0].lerp(Vector3(0.1, -0.22, -0.36 + loose * 0.1), up)
			grip[0] = lerpf(grip[0], 1.0 - loose, up)
		"chop":
			var lift := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.38, 0.55, t))
			var strike := smoothstep(0.36, 0.55, t) * (1.0 - smoothstep(0.7, 1.0, t))
			pos[1] += Vector3(-0.1 * lift - 0.2 * strike, 0.22 * lift - 0.1 * strike, 0.06 * lift - 0.2 * strike)
			rot[1] += Vector3(1.2 * lift - 1.4 * strike, 0.2 * lift, 0)
		"backhand":
			var sweep := smoothstep(0.1, 0.65, t)
			var out := _pulse(t, 0.0, 1.0)
			pos[1] += Vector3(lerpf(-0.45, 0.14, sweep) * out, out * 0.07, -out * 0.14)
			rot[1] += Vector3(0, lerpf(1.1, -0.7, sweep) * out, out * 0.9)
		"thrust":
			var poke := _pulse(t, 0.1, 0.9)
			pos[1] += Vector3(-0.22 * poke, 0.08 * poke, -0.3 * poke)
			rot[1] += Vector3(-0.9 * poke, 0.1 * poke, 0)
		"heavy":
			var lift := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.45, 0.6, t))
			var strike := smoothstep(0.43, 0.6, t) * (1.0 - smoothstep(0.75, 1.0, t))
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				pos[i] = pos[i].lerp(Vector3(side * 0.09, -0.06, -0.38), lift).lerp(Vector3(side * 0.09, -0.38, -0.6), strike)
				rot[i].x += 1.1 * lift - 0.9 * strike
				grip[i] = 1.0
		"surge":
			var up := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.75, 1.0, t))
			for i in range(2):
				var side := -1.0 if i == 0 else 1.0
				pos[i] = pos[i].lerp(Vector3(side * 0.2, -0.1 + sin(clock * 30.0) * 0.008, -0.45), up)
				rot[i].x += 0.8 * up
				grip[i] = lerpf(grip[i], 1.0, up)
		"equip":
			pos[1].y -= (1.0 - t) * 0.28
			rot[1].x -= (1.0 - t) * 0.9
		"cast":
			var back := _pulse(t, 0.0, 0.6)
			var flick := _pulse(t, 0.45, 1.0)
			rot[1].x += back * 0.9 - flick * 0.7
			pos[1] += Vector3(0, back * 0.12, back * 0.08 - flick * 0.15)
		"check":
			var up := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.8, 1.0, t))
			pos[0] = pos[0].lerp(Vector3(-0.1, -0.2, -0.38), up)
			rot[0] += Vector3(0.5, -0.8, sin(t * TAU) * 0.8) * up
			grip[0] += (0.5 + sin(clock * 5.0) * 0.5) * up
	for i in range(2):
		var direction := 1.0 if i == 0 else -1.0
		hips[i].rotation.x = step * 0.5 * direction
		knees[i].rotation.x = -maxf(0.0, cos(walk) * direction) * 0.7 * amount
		var weight := 1.0 - exp(-delta * 22.0)
		arms[i].position = arms[i].position.lerp(pos[i], weight)
		arms[i].rotation = arms[i].rotation.lerp(rot[i], weight)
		curl[i] = lerpf(curl[i], grip[i], weight)
	curl_hands()
	shake = maxf(0.0, shake - delta * 0.6)
	var camera := player.get_node("Camera3D") as Camera3D
	camera.v_offset = absf(sin(walk)) * lerpf(0.045, 0.075, sprint) * amount - land * 0.08 + randf_range(-0.12, 0.12) * shake
