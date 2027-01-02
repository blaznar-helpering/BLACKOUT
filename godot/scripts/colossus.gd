extends Node3D
# THE COLOSSUS (Story Bible): enormous, no legs, five pairs of arms, the first pair
# crusted in crimson orishanite that heals it, the second in cyanite, and a final Goliath pair that holds it up and moves it.
# First: shoot out the orishanite, or every wound closes again.
# Phase 1: drop hanging rocks; it catches them on the cyanite, which breaks.
# Phase 2: its Goliath hands stay down after a slam; strike them until both give out.
# Phase 3: lure the crippled giant under the last rock.

const FORM := preload("res://scripts/colossus_mesh.gd")
const AUDIO := preload("res://scripts/colossus_audio.gd")
const DIFFICULTY := preload("res://scripts/difficulty.gd")
const STOP := 11.0
const ITEMS := preload("res://scripts/items.gd")
const HAND_HEALTH := 3
const SHOULDER_Y := [16.0, 14.3, 11.9, 10.0]

var game: Node3D
var level: Node3D
var state := "dormant" # dormant, waking, fight, stagger, dead
var state_time := 0.0
var phase := 1
var cyanite := 2
var red_health := [3, 3]
var hand_health := [HAND_HEALTH, HAND_HEALTH]
var clock := 0.0
var body: Node3D
var head: Node3D
var flesh: ShaderMaterial
var arms: Array = [] # Four ordinary pairs, [left, right] per pair from the top.
var goliath: Array = []
var drops: Array = []
var attack := ""
var attack_time := 0.0
var attack_hand := 0
var target := Vector3.ZERO
var cooldown := 2.5
var attack_count := 0
var planted := [0.0, 0.0] # Seconds a Goliath hand stays down and open to a strike.
var ring: MeshInstance3D
var ring_radius := -1.0
var shadow: MeshInstance3D
var rock: MeshInstance3D
var rock_from := Vector3.ZERO
var sounds := {}
var flash := 0.0
var bar: ProgressBar
var hint: Label
var hud: CanvasLayer
var unfold := 0.0
var lift := 0.0

# ---------- building the body ----------

static func skin() -> ShaderMaterial:
	return FORM.skin()

func setup(owner_game: Node3D, owner_level: Node3D) -> void:
	game = owner_game
	level = owner_level
	flesh = FORM.skin()
	sounds = AUDIO.players(self)
	body = Node3D.new()
	add_child(body)
	_build_torso()
	_build_head()
	var dark := FORM.skin(Color(0.38, 0.3, 0.31), Color(0.12, 0.08, 0.1))
	dark.set_shader_parameter("pale", Color(0.38, 0.3, 0.31))
	for pair in range(4):
		for i in range(2):
			var side := -1.0 if i == 0 else 1.0
			var crust := 2 if pair == 0 else (1 if pair == 1 else 0)
			var length: float = [6.2, 7.0, 5.4, 4.6][pair]
			var radius: float = [0.72, 0.9, 0.62, 0.52][pair]
			var shoulder := Vector3(side * [3.9, 4.3, 3.2, 2.5][pair], SHOULDER_Y[pair], [0.0, 0.5, 0.5, 0.3][pair])
			var pole: Vector3 = [Vector3(side, 0.5, -0.8), Vector3(side, -0.3, -0.5), Vector3(side, -0.5, -0.7), Vector3(side, -0.6, -0.4)][pair]
			var arm := _arm(shoulder, length, length, radius, pole, flesh, crust, pair * 2 + i)
			arm["side"] = side
			arm["rest"] = Vector3(side * [12.0, 11.0, 9.0, 5.8][pair], [22.0, 11.5, 8.0, 4.8][pair], [5.0, 4.5, 5.0, 4.5][pair])
			arm["folded"] = Vector3(-side * 1.2, SHOULDER_Y[pair] - 1.5, [3.6, 4.2, 3.8, 3.0][pair])
			arms.append(arm)
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var arm := _arm(Vector3(side * 4.3, 13.4, -1.2), 10.0, 11.0, 1.7, Vector3(side, 0.55, -0.6), dark, 0, 20 + i)
		arm["side"] = side
		arm["foot"] = to_global(Vector3(side * 9.0, 1.0, 4.0))
		arm["from"] = arm["foot"]
		arm["step"] = 1.0
		_add_wrist_target(arm, i)
		goliath.append(arm)
	var hard := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 3.0
	capsule.height = 14.0
	shape.shape = capsule
	shape.position.y = 9.0
	hard.add_child(shape)
	add_child(hard)
	# A cold fill light so its shape reads against the dark rock.
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 13.0, 12.0)
	fill.light_color = Color(0.7, 0.75, 0.9)
	fill.light_energy = 1.1
	fill.omni_range = 22.0
	add_child(fill)
	_build_effects()
	_build_hud()
	_build_traps()
	_animate(0.0)

func _build_torso() -> void:
	# [from, to, radius at from, radius at to]
	var parts := [
		[Vector3(0, 6.0, -1.9), Vector3(0, 7.6, -1.0), 0.35, 1.25],
		[Vector3(0, 7.6, -1.0), Vector3(0, 10.4, -0.3), 1.25, 2.1],
		[Vector3(0, 10.4, -0.3), Vector3(0, 13.0, 0.0), 2.1, 2.8],
		[Vector3(-2.0, 14.4, 0.1), Vector3(2.0, 14.4, 0.1), 2.7, 2.7],
		[Vector3(-3.2, 16.0, -0.4), Vector3(3.2, 16.0, -0.4), 1.5, 1.5],
		[Vector3(0, 15.6, -1.9), Vector3(0, 13.0, -1.6), 2.4, 1.5],
		[Vector3(-1.6, 14.6, 1.7), Vector3(-0.5, 14.0, 2.3), 1.35, 1.0],
		[Vector3(1.6, 14.6, 1.7), Vector3(0.5, 14.0, 2.3), 1.35, 1.0],
		[Vector3(0, 15.8, 0.6), Vector3(0, 17.2, 2.2), 1.5, 1.15]]
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		for pair in range(4):
			var at := Vector3(side * [3.9, 4.3, 3.2, 2.5][pair], SHOULDER_Y[pair], [0.0, 0.5, 0.5, 0.3][pair])
			parts.append([at * Vector3(0.4, 1.0, 0.5), at, 0.9, [0.95, 1.15, 0.85, 0.75][pair]])
		parts.append([Vector3(side * 2.0, 14.6, -1.2), Vector3(side * 4.3, 13.4, -1.2), 2.0, 1.85])
		# Ribs standing out under the skin.
		for k in range(5):
			var y := 12.9 - k * 0.72
			parts.append([Vector3(side * 0.35, y + 0.35, 2.55 - k * 0.38), Vector3(side * (2.5 - k * 0.28), y - 0.25, 1.35 - k * 0.22), 0.26, 0.2])
	# A ridge of spine down the back.
	for k in range(10):
		var y := 16.4 - k * 0.95
		var back := -3.9 + maxf(0.0, float(k) - 3.0) * 0.33
		parts.append([Vector3(0, y, back + 0.5), Vector3(0, y + 0.25, back - 0.45), 0.42, 0.12])
	var mesh := FORM.blob(parts, Vector3(-6.6, 5.2, -5.2), Vector3(6.6, 18.8, 4.6), 0.34, 0.75)
	FORM.instance(body, mesh, flesh)

func _build_head() -> void:
	head = Node3D.new()
	head.position = Vector3(0, 17.4, 2.5)
	body.add_child(head)
	var parts := [
		[Vector3(0, 0.6, -0.4), Vector3(0, 0.5, 0.7), 1.25, 1.0],
		[Vector3(-0.75, 0.75, 0.75), Vector3(0.75, 0.75, 0.75), 0.45, 0.45],
		[Vector3(0, -0.55, 0.1), Vector3(0, -0.95, 1.35), 0.75, 0.45],
		[Vector3(-0.8, 0.0, 0.3), Vector3(-0.4, -0.7, 1.1), 0.42, 0.28],
		[Vector3(0.8, 0.0, 0.3), Vector3(0.4, -0.7, 1.1), 0.42, 0.28]]
	FORM.instance(head, FORM.blob(parts, Vector3(-2.0, -1.8, -1.9), Vector3(2.0, 2.2, 2.2), 0.16, 0.35), flesh)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.75, 0.9, 1.0)
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	for x in [-0.52, 0.52]:
		FORM.instance(head, ball, eye, Vector3(x, 0.38, 1.66))
	var tooth := CylinderMesh.new()
	tooth.top_radius = 0.0
	tooth.bottom_radius = 0.09
	tooth.height = 0.42
	tooth.radial_segments = 5
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.55, 0.52, 0.42)
	for k in range(9):
		var x := (k - 4) * 0.16
		var z := 1.72 - absf(x) * 0.55
		FORM.instance(head, tooth, bone, Vector3(x, -0.5, z))
		var upper := FORM.instance(head, tooth, bone, Vector3(x, -0.12, z))
		upper.rotation.x = PI

func _hand(radius: float, material: Material, side: float, seed_value: int) -> Node3D:
	var hand := Node3D.new()
	body.add_child(hand)
	var palm := FORM.instance(hand, FORM.limb(radius * 1.5, radius * 0.95, radius * 1.15, 0.1, seed_value), material)
	palm.rotation.x = PI * 0.5
	palm.scale = Vector3(1.25, 1.0, 0.65)
	var claw := CylinderMesh.new()
	claw.top_radius = 0.0
	claw.bottom_radius = radius * 0.16
	claw.height = radius * 0.75
	claw.radial_segments = 6
	var horn := StandardMaterial3D.new()
	horn.albedo_color = Color(0.06, 0.05, 0.05)
	horn.roughness = 0.25
	var joints: Array = []
	for f in range(5):
		var thumb := f == 4
		var root := Node3D.new()
		root.position = Vector3(-side * radius * 1.15, 0, radius * 0.5) if thumb else Vector3((f - 1.5) * radius * 0.65, 0, radius * 1.55)
		root.rotation.y = -side * 0.9 if thumb else (f - 1.5) * 0.14
		hand.add_child(root)
		var parent: Node3D = root
		var length := radius * (0.8 if thumb else 1.0 - absf(f - 1.5) * 0.09)
		for k in range(3):
			var joint := Node3D.new()
			joint.position.z = 0.0 if k == 0 else length
			parent.add_child(joint)
			var thick := radius * (0.36 - k * 0.07)
			var bone := FORM.instance(joint, FORM.limb(length, thick, thick * 0.8, 0.12, seed_value + f * 3 + k), material)
			bone.rotation.x = PI * 0.5
			joints.append(joint)
			parent = joint
		var nail := FORM.instance(parent, claw, horn, Vector3(0, -radius * 0.05, length + radius * 0.22))
		nail.rotation.x = PI * 0.5 + 0.35
	hand.set_meta("joints", joints)
	return hand

func _curl(hand: Node3D, amount: float) -> void:
	var joints: Array = hand.get_meta("joints")
	for i in range(joints.size()):
		var joint: Node3D = joints[i]
		joint.rotation.x = amount * (0.35 if i % 3 == 0 else 0.6)

func _arm(shoulder: Vector3, upper: float, lower: float, radius: float, pole: Vector3, material: Material, crust: int, seed_value: int) -> Dictionary:
	var a := FORM.instance(body, FORM.limb(upper, radius * 1.05, radius * 0.7, 0.32, seed_value * 7 + 1), material)
	var b := FORM.instance(body, FORM.limb(lower, radius * 0.8, radius * 0.55, 0.42, seed_value * 7 + 2), material)
	var hand := _hand(radius, material, signf(shoulder.x), seed_value * 11)
	var arm := {"shoulder": shoulder, "upper": upper, "lower": lower, "pole": pole, "a": a, "b": b, "hand": hand, "end": shoulder + pole, "crust": []}
	if crust > 0:
		var red := crust == 2
		for entry in [[a, upper, radius, 130], [b, lower, radius * 0.75, 150]]:
			var shards := FORM.crystals(float(entry[1]), float(entry[2]), int(entry[3]), seed_value + int(entry[3]), red)
			(entry[0] as Node3D).add_child(shards)
			arm["crust"].append(shards)
		var knuckles := FORM.crystals(radius * 1.4, radius * 0.7, 34, seed_value + 9, red)
		knuckles.rotation.x = PI * 0.5
		hand.add_child(knuckles)
		arm["crust"].append(knuckles)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.1, 0.12) if red else Color(0.2, 0.45, 1.0)
		glow.light_energy = 1.6
		glow.omni_range = 9.0
		glow.position.y = upper * 0.7
		a.add_child(glow)
		arm["crust"].append(glow)
	return arm

# Two-bone reach: puts the hand as close to the target as the arm allows.
func _reach(arm: Dictionary, goal: Vector3, curl: float) -> void:
	var shoulder: Vector3 = arm["shoulder"]
	var a: float = arm["upper"]
	var b: float = arm["lower"]
	var away := goal - shoulder
	var distance := clampf(away.length(), absf(a - b) + 0.6, a + b - 0.05)
	var direction := away.normalized()
	var end := shoulder + direction * distance
	var along := (a * a - b * b + distance * distance) / (2.0 * distance)
	var pole: Vector3 = arm["pole"]
	var bend := (pole - direction * pole.dot(direction)).normalized()
	var elbow := shoulder + direction * along + bend * sqrt(maxf(a * a - along * along, 0.0))
	arm["elbow"] = elbow
	_point(arm["a"], shoulder, elbow)
	_point(arm["b"], elbow, end)
	var hand: Node3D = arm["hand"]
	hand.position = end
	arm["end"] = end
	var flat := Vector3(end.x - elbow.x, 0, end.z - elbow.z)
	var grounded := clampf(1.0 - (to_global(body.transform * end).y - 1.0) / 4.0, 0.0, 1.0)
	var forward := (end - elbow).normalized().lerp((flat.normalized() + Vector3(0, 0, 1.4)).normalized(), grounded).normalized()
	var x := Vector3.UP.cross(forward).normalized()
	if x.length() < 0.5:
		x = Vector3.RIGHT
	hand.basis = Basis(x, forward.cross(x), forward)
	_curl(hand, curl)

func _point(node: Node3D, from: Vector3, to: Vector3) -> void:
	var y := (to - from).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(x, y, x.cross(y)), from)

func _add_wrist_target(arm: Dictionary, index: int) -> void:
	var solid := StaticBody3D.new()
	solid.top_level = true
	solid.add_to_group("strike")
	solid.set_meta("action", func() -> void: strike(index))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5.0, 3.2, 5.0)
	shape.shape = box
	solid.add_child(shape)
	var label := Label3D.new()
	label.text = "STRIKE [ATTACK]"
	label.font_size = 64
	label.pixel_size = 0.008
	label.position.y = 2.6
	label.modulate = Color(0.75, 0.9, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	solid.add_child(label)
	add_child(solid)
	solid.position = Vector3(0, -30, 0)
	solid.hide()
	arm["wrist"] = solid

func _build_effects() -> void:
	shadow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.05
	var shade := StandardMaterial3D.new()
	shade.albedo_color = Color(0, 0, 0, 0.75)
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = shade
	shadow.mesh = disc
	shadow.top_level = true
	shadow.hide()
	add_child(shadow)
	ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	var dust := StandardMaterial3D.new()
	dust.albedo_color = Color(0.7, 0.75, 0.85, 0.55)
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = dust
	ring.mesh = torus
	ring.top_level = true
	ring.hide()
	add_child(ring)
	rock = MeshInstance3D.new()
	var lump := SphereMesh.new()
	lump.radius = 1.4
	lump.height = 2.4
	lump.radial_segments = 7
	lump.rings = 4
	rock.mesh = lump
	rock.material_override = game._material(Color(0.25, 0.22, 0.2), 0.0, 0.95, Color.BLACK, "rock")
	rock.top_level = true
	rock.hide()
	add_child(rock)

func _burst(at: Vector3, color: Color, size: float, amount: int, speed: float) -> void:
	var piece := BoxMesh.new()
	piece.size = Vector3(size, size * 0.6, size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = color.b > color.r * 2.0
	material.emission = color * 0.5
	piece.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = piece
	particles.amount = amount
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.lifetime = 1.8
	particles.direction = Vector3.UP
	particles.spread = 75.0
	particles.initial_velocity_min = speed * 0.3
	particles.initial_velocity_max = speed
	particles.gravity = Vector3(0, -14, 0)
	particles.scale_amount_min = 0.4
	particles.scale_amount_max = 1.6
	level.add_child(particles)
	particles.global_position = at
	particles.emitting = true
	get_tree().create_timer(3.0, false).timeout.connect(particles.queue_free)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 6
	add_child(hud)
	var stack := VBoxContainer.new()
	stack.anchor_left = 0.5
	stack.anchor_right = 0.5
	stack.offset_left = -260
	stack.offset_right = 260
	stack.offset_top = 14
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(stack)
	var title := Label.new()
	title.text = "THE  COLOSSUS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	stack.add_child(title)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(520, 14)
	bar.max_value = 2 + 2 + HAND_HEALTH * 2 + 1
	red_health = [int(DIFFICULTY.value("red")), int(DIFFICULTY.value("red"))]
	bar.value = bar.max_value
	bar.show_percentage = false
	stack.add_child(bar)
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 18)
	stack.add_child(hint)
	hud.hide()

func _title_card(text: String, small: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stack)
	for entry in [[text, 74], [small, 24]]:
		var label := Label.new()
		label.text = str(entry[0])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", int(entry[1]))
		stack.add_child(label)
	stack.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(stack, "modulate:a", 1.0, 0.6)
	tween.tween_interval(2.6)
	tween.tween_property(stack, "modulate:a", 0.0, 1.0)
	tween.tween_callback(layer.queue_free)

# ---------- hanging rocks ----------

func _build_traps() -> void:
	var stone: Material = game._material(Color(0.32, 0.29, 0.26), 0.0, 0.95, Color.BLACK, "rock")
	var wood: Material = game._material(Color(0.4, 0.12, 0.08), 0.0, 0.8)
	for points in [[Vector3(-22, 0, -8), Vector3(-32, 0, -8)], [Vector3(22, 0, -8), Vector3(32, 0, -8)], [Vector3(0, 0, 20), Vector3(0, 0, 30)]]:
		var under: Vector3 = points[0]
		var post: Vector3 = points[1]
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 3.6
		cone.bottom_radius = 0.2
		cone.height = 11.0
		cone.radial_segments = 8
		spike.mesh = cone
		spike.material_override = stone
		spike.position = under + Vector3(0, 33, 0)
		level.add_child(spike)
		var lamp := OmniLight3D.new()
		lamp.position = under + Vector3(0, 24, 0)
		lamp.light_color = Color(0.8, 0.88, 1.0)
		lamp.light_energy = 1.6
		lamp.omni_range = 15.0
		level.add_child(lamp)
		# A ring on the floor shows where the rock will land.
		var mark := MeshInstance3D.new()
		var circle := TorusMesh.new()
		circle.inner_radius = 3.3
		circle.outer_radius = 3.6
		var chalk := StandardMaterial3D.new()
		chalk.albedo_color = Color(0.75, 0.78, 0.8)
		circle.material = chalk
		mark.mesh = circle
		mark.position = under + Vector3(0, 0.03, 0)
		mark.scale.y = 0.15
		level.add_child(mark)
		var box := StaticBody3D.new()
		box.position = post + Vector3(0, 0.7, 0)
		box.add_to_group("action")
		var drop := {"spike": spike, "under": under, "used": false, "post": box}
		box.set_meta("action", func() -> void: detonate(drop))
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
	if drop["used"] or state == "dead":
		return false
	if phase == 2:
		game._set_status_message("IT WOULD CATCH IT. BRING DOWN ITS GOLIATH ARMS FIRST")
		return false
	var under: Vector3 = drop["under"]
	var gap := Vector2(position.x - under.x, position.z - under.z).length()
	if gap > 12.0:
		game._set_status_message("NOT YET. IT IS %d m FROM THE HANGING ROCK" % int(gap))
		return false
	if red_left() > 0:
		# The rock lands a wound and the orishanite closes it. The charge is not spent.
		_wake_now()
		_heal_show()
		game._set_status_message("THE CRIMSON CRYSTALS HEAL IT. SHOOT THEM OUT FIRST")
		return false
	drop["used"] = true
	(drop["post"] as Node3D).hide()
	_wake_now()
	_cancel_attack()
	state = "stagger"
	state_time = 4.0
	var spike: MeshInstance3D = drop["spike"]
	var tween := create_tween()
	tween.tween_property(spike, "position", position + Vector3(0, 19, 0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_burst(spike.global_position, Color(0.3, 0.27, 0.24), 0.9, 60, 12.0)
		spike.queue_free()
		sounds["boom"].play()
		level.quake(1.0)
		flash = 0.8
		if phase == 1 or state != "dead":
			_break_cyanite())
	if phase == 3:
		_die()
		return true
	cyanite -= 1
	if cyanite <= 0:
		phase = 2
	_update_bar()
	return true

# The rock lands on a cyanite arm; that arm's crust bursts off.
func _break_cyanite() -> void:
	var i := 1 - maxi(cyanite, 0)
	if i < 0 or i > 1 or state == "dead":
		return
	var arm: Dictionary = arms[2 + i]
	if (arm["crust"] as Array).is_empty():
		return
	_burst((arm["hand"] as Node3D).global_position, Color(0.08, 0.3, 0.9), 0.45, 90, 13.0)
	_burst((arm["b"] as Node3D).global_position, Color(0.08, 0.3, 0.9), 0.6, 60, 10.0)
	for node in arm["crust"]:
		node.queue_free()
	arm["crust"] = []
	sounds["shatter"].play()
	sounds["roar"].play()
	game._set_status_message("THE CYANITE SHATTERS" if phase == 1 else "ITS SHIELD IS GONE. STRIKE THE HANDS IT STANDS ON")

# ---------- striking the Goliath hands ----------

func red_left() -> int:
	return int(red_health[0] > 0) + int(red_health[1] > 0)

func _heal_show() -> void:
	sounds["roar"].play()
	for i in range(2):
		if red_health[i] > 0:
			_burst((arms[i]["hand"] as Node3D).global_position, Color(0.7, 0.02, 0.06), 0.35, 40, 6.0)
	var full := bar.value
	bar.value = full - 2.0
	create_tween().tween_property(bar, "value", full, 2.0)

# An arrow or energy blast travelling from one point to another this frame.
# Where a hunting arrow should go.
func weak_point() -> Vector3:
	if state == "dead":
		return Vector3.INF
	for i in range(2):
		if red_health[i] > 0:
			return body.global_transform * (arms[i]["elbow"] as Vector3)
	for i in range(2):
		if planted[i] > 0.0 and hand_health[i] > 0:
			return (goliath[i]["wrist"] as Node3D).global_position
	return body.global_transform * Vector3(0, 13.5, 0)

func projectile_hit(from: Vector3, to: Vector3, damage: int) -> bool:
	if state == "dead":
		return false
	var inverse := body.global_transform.affine_inverse()
	var a: Vector3 = inverse * from
	var b: Vector3 = inverse * to
	for i in range(2):
		if red_health[i] <= 0:
			continue
		var arm: Dictionary = arms[i]
		for segment in [[arm["shoulder"].lerp(arm["elbow"], 0.35), arm["elbow"]], [arm["elbow"], arm["end"]]]:
			var near := Geometry3D.get_closest_points_between_segments(a, b, segment[0], segment[1])
			if near[0].distance_to(near[1]) < 2.1:
				_wound_red(i, damage, body.global_transform * near[0])
				return true
	for i in range(2):
		if planted[i] > 0.0 and hand_health[i] > 0:
			var at: Vector3 = (goliath[i]["wrist"] as Node3D).global_position
			if Geometry3D.get_closest_point_to_segment(at, from, to).distance_to(at) < 3.0:
				if phase >= 2 and red_left() == 0:
					_wound_hand(i, damage)
				else:
					game._set_status_message("IT SHRUGS THAT OFF")
				return true
	var chest := Geometry3D.get_closest_point_to_segment(Vector3(0, 13.5, 0), a, b)
	if chest.distance_to(Vector3(0, 13.5, 0)) < 3.4:
		_wake_now()
		_burst(body.global_transform * chest, Color(0.16, 0.02, 0.03), 0.2, 12, 4.0)
		game._set_status_message("THE WOUND CLOSES. AIM FOR THE CRIMSON CRYSTALS" if red_left() > 0 else "ARROWS CAN'T REACH ANYTHING VITAL THERE")
		return true
	return false

func _wound_red(i: int, damage: int, at: Vector3) -> void:
	_wake_now()
	red_health[i] -= damage
	flash = 0.5
	sounds["strike"].play()
	_burst(at, Color(0.85, 0.03, 0.08), 0.3, 30, 8.0)
	if red_health[i] > 0:
		game._set_status_message("THE ORISHANITE CRACKS  (%d)" % red_health[i])
	else:
		var arm: Dictionary = arms[i]
		_burst((arm["b"] as Node3D).global_position, Color(0.85, 0.03, 0.08), 0.6, 90, 12.0)
		for node in arm["crust"]:
			node.queue_free()
		arm["crust"] = []
		sounds["shatter"].play()
		sounds["roar"].play()
		level.quake(0.6)
		game._set_status_message("ORISHANITE SHATTERED" if red_left() > 0 else "IT CAN NO LONGER HEAL. BREAK THE BLUE ARMS WITH THE ROCKS")
	_update_bar()

func strike(index: int) -> bool:
	if state == "dead" or planted[index] <= 0.0 or hand_health[index] <= 0:
		return false
	if red_left() > 0:
		game._set_status_message("THE CUT CLOSES AT ONCE. SHOOT OUT THE CRIMSON CRYSTALS")
		return false
	if phase < 2:
		game._set_status_message("THE CYANITE ARMS KNOCK YOUR BLOW ASIDE. BREAK THEM WITH THE ROCKS")
		sounds["shatter"].play()
		return false
	if int(ITEMS.MELEE.get(game.backpack.held(), [0])[0]) <= 0:
		game._set_status_message("BARE HANDS WON'T DO IT. HOLD A WEAPON OR TOOL")
		return false
	var held: String = game.backpack.held()
	if held == "red_blade":
		game._set_health(game.health + 10.0)
	_wound_hand(index, int(ITEMS.MELEE[held][0]) * game.power())
	return true

func _wound_hand(index: int, damage: int) -> void:
	hand_health[index] = maxi(hand_health[index] - damage, 0)
	flash = 0.5
	sounds["strike"].play()
	_burst((goliath[index]["wrist"] as Node3D).global_position, Color(0.16, 0.02, 0.03), 0.3, 30, 7.0)
	planted[index] = 0.0
	if hand_health[index] <= 0:
		sounds["roar"].play()
		level.quake(0.9)
		game._set_status_message("ITS GOLIATH ARM BUCKLES")
		state = "stagger"
		state_time = 3.5
		_cancel_attack()
		if hand_health[0] <= 0 and hand_health[1] <= 0:
			phase = 3
			game._set_status_message("IT CAN BARELY HOLD ITSELF UP. LURE IT UNDER THE LAST ROCK")
	else:
		game._set_status_message("IT FLINCHES  (%d)" % hand_health[index])
	_update_bar()

func _update_bar() -> void:
	var left := red_left() + cyanite + maxi(hand_health[0], 0) + maxi(hand_health[1], 0) + (0 if state == "dead" else 1)
	bar.value = left
	if red_left() > 0:
		hint.text = "Its crimson arms heal it. Shoot the orishanite with your bow."
		return
	match phase:
		1:
			hint.text = "Lure it under a hanging rock, then blow the charge."
		2:
			hint.text = "Dodge its slam, then STRIKE the hand it leaves on the ground. JUMP the shockwave."
		3:
			hint.text = "It is crippled. Lure it under the last rock."

# ---------- waking and dying ----------

func _wake_now() -> void:
	if state == "dormant" or state == "waking":
		state = "fight"
		unfold = 1.0
		hud.show()
		_update_bar()
		if not sounds["drums"].playing:
			sounds["drums"].play()

func _wake() -> void:
	state = "waking"
	state_time = 6.0
	sounds["roar"].play()
	level.quake(1.0)
	var seen := bool(SaveManager.current_save.get("world_flags", {}).get("colossus_seen", false))
	if seen:
		state_time = 2.0
	else:
		SaveManager.set_world_flag("colossus_seen", true)
	_title_card("THE COLOSSUS", "It has no legs. It does not need them.")

func _die() -> void:
	state = "dead"
	state_time = 0.0
	attack = ""
	planted = [0.0, 0.0]
	for arm in goliath:
		(arm["wrist"] as Node3D).position.y = -30.0
		(arm["wrist"] as Node3D).hide()
	shadow.hide()
	ring.hide()
	rock.hide()
	bar.value = 0
	hint.text = ""
	sounds["drums"].stop()
	sounds["roar"].play()
	SaveManager.set_world_flag("chapter_4_complete", true)
	_spoils()
	var tween := create_tween()
	tween.tween_interval(3.5)
	tween.tween_callback(func() -> void:
		hud.hide()
		level.quake(1.0)
		sounds["boom"].play()
		_burst(global_position + Vector3(0, 1, 0), Color(0.35, 0.32, 0.3), 0.8, 90, 11.0)
		_title_card("CHAPTER 04 COMPLETE", "The Colossus lies still.  To be continued."))

# ---------- spoils ----------

func _spoils() -> void:
	_node("CYANITE  [USE WITH PICKAXE]", "cyanite", position + Vector3(-9, 0, 10), false)
	_node("ORISHANITE  [USE WITH PICKAXE]", "orishanite", position + Vector3(9, 0, 10), true)
	var post := _action_box(position + Vector3(0, 0, 20), Vector3(1.0, 1.4, 1.0), "WAKE IT AGAIN [USE]\n(keep your gear)")
	post.set_meta("action", func() -> void: get_tree().reload_current_scene.call_deferred())

func _action_box(at: Vector3, size: Vector3, text: String) -> StaticBody3D:
	var box := StaticBody3D.new()
	box.add_to_group("action")
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = size
	shape.shape = solid
	shape.position.y = size.y * 0.5
	box.add_child(shape)
	var label := Label3D.new()
	label.text = text
	label.font_size = 44
	label.pixel_size = 0.006
	label.position.y = size.y + 0.7
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	box.add_child(label)
	level.add_child(box)
	box.global_position = at
	return box

func _node(title: String, ore: String, at: Vector3, red: bool) -> void:
	var box := _action_box(at, Vector3(2.4, 1.8, 2.4), title)
	box.add_to_group("strike")
	var shards := FORM.crystals(1.0, 1.0, 40, 7 if red else 8, red)
	box.add_child(shards)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.1, 0.12) if red else Color(0.2, 0.45, 1.0)
	glow.omni_range = 7.0
	glow.position.y = 2.0
	box.add_child(glow)
	var left := [3]
	box.set_meta("action", func() -> void:
		if not ITEMS.is_kind(game.backpack.held(), "pickaxe"):
			game._set_status_message("HOLD A PICKAXE TO MINE IT")
			return
		left[0] -= 1
		game.backpack.add(ore, 6)
		sounds["strike"].play()
		_burst(box.global_position + Vector3(0, 1, 0), Color(0.85, 0.03, 0.08) if red else Color(0.08, 0.3, 0.9), 0.2, 24, 6.0)
		game._set_status_message("+6 %s ORE   (craft with it in your backpack)" % ore.to_upper())
		if left[0] <= 0:
			box.queue_free())

# ---------- attacks ----------

func _cancel_attack() -> void:
	attack = ""
	attack_time = 0.0
	planted = [0.0, 0.0]
	shadow.hide()
	ring.hide()
	ring_radius = -1.0
	rock.hide()
	cooldown = 2.0

func _choose_attack(distance: float) -> void:
	var player: CharacterBody3D = game.player
	attack_count += 1
	target = Vector3(player.global_position.x, 0.0, player.global_position.z)
	attack_time = 0.0
	if distance < 12.0 and attack_count % 3 == 0:
		attack = "swipe"
	elif phase >= 2 and attack_count % 4 == 2:
		attack = "shock"
		target = global_position + (target - global_position).limit_length(9.0)
	elif distance > 18.0 or attack_count % 5 == 4:
		if distance > 40.0:
			return
		attack = "throw"
		sounds["strike"].play()
	elif distance < 17.0:
		attack = "slam"
	else:
		return
	# Use the good hand nearest to the target.
	attack_hand = 0 if to_local(target).x < 0.0 else 1
	if hand_health[attack_hand] <= 0:
		attack_hand = 1 - attack_hand
	if attack in ["slam", "shock"] and hand_health[attack_hand] <= 0:
		attack = "throw"
	if attack == "slam" or attack == "throw":
		shadow.position = target + Vector3(0, 0.05, 0)
		shadow.scale = Vector3.ONE
		shadow.show()

func _hurt_player(at: Vector3, radius: float, amount: float, reason: String) -> void:
	var player: CharacterBody3D = game.player
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < radius:
		game._damage(amount, reason)
		game._set_status_message("%s  -%d" % [reason.to_upper(), int(amount * (1.0 - game.backpack.armor()))])

func _run_attack(delta: float) -> void:
	var before := attack_time
	attack_time += delta
	var player: CharacterBody3D = game.player
	match attack:
		"slam", "shock":
			if attack_time < 1.6:
				shadow.scale = Vector3.ONE * lerpf(1.0, 4.4, attack_time / 1.6)
			if before < 1.6 and attack_time >= 1.6:
				shadow.hide()
				sounds["boom"].play()
				level.quake(0.9)
				_burst(target + Vector3(0, 0.4, 0), Color(0.34, 0.31, 0.29), 0.5, 45, 9.0)
				if attack == "slam":
					_hurt_player(target, 4.2, 26.0, "Crushed by the Colossus")
					if hand_health[attack_hand] > 0:
						planted[attack_hand] = 3.2
				else:
					ring_radius = 1.0
					ring.position = target + Vector3(0, 0.25, 0)
					ring.show()
					for i in range(2):
						if hand_health[i] > 0:
							planted[i] = 3.0
			if attack_time > 5.4:
				_end_attack()
		"swipe":
			if before < 1.1 and attack_time >= 1.1:
				sounds["boom"].play()
				var away := player.global_position - global_position
				away.y = 0.0
				if away.length() < 12.5 and player.global_position.y < 2.5:
					game._damage(18.0, "Cut by the cyanite" if cyanite > 0 else "Thrown by the Colossus")
					player.global_position += away.normalized() * 5.0
			if attack_time > 2.2:
				_end_attack()
		"throw":
			var hand: Node3D = arms[0 if attack_hand == 0 else 1]["hand"]
			if attack_time < 1.0:
				rock.show()
				rock.global_position = hand.global_position
				rock_from = rock.global_position
				target = Vector3(player.global_position.x, 0.0, player.global_position.z) if attack_time < 0.7 else target
				shadow.position = target + Vector3(0, 0.05, 0)
				shadow.scale = Vector3.ONE * lerpf(1.0, 3.2, attack_time)
			elif attack_time < 2.1:
				var t := (attack_time - 1.0) / 1.1
				rock.global_position = rock_from.lerp(target + Vector3(0, 0.8, 0), t) + Vector3(0, sin(t * PI) * 7.0, 0)
				rock.rotation += Vector3(delta * 4.0, delta * 3.0, 0)
			elif before < 2.1:
				shadow.hide()
				rock.hide()
				sounds["boom"].play()
				level.quake(0.4)
				_burst(target + Vector3(0, 0.5, 0), Color(0.28, 0.25, 0.22), 0.6, 35, 9.0)
				_hurt_player(target, 3.2, 18.0, "Hit by a thrown rock")
			if attack_time > 2.8:
				_end_attack()

func _end_attack() -> void:
	attack = ""
	cooldown = [2.2, 1.7, 2.0][phase - 1]

# ---------- animation ----------

func _animate(delta: float) -> void:
	clock += delta
	var dead := state == "dead"
	var hurt := state == "stagger"
	var breath := sin(clock * 1.25)
	var legs_left := int(hand_health[0] > 0) + int(hand_health[1] > 0)
	# The body hangs between the Goliath arms, lower as they fail.
	var wanted: float = [-6.2, -3.4, 0.0][legs_left]
	if state == "dormant":
		wanted = -5.0
	elif dead:
		wanted = -6.8
	lift = lerpf(lift, wanted, minf(1.0, delta * (1.2 if state != "waking" else 0.6)))
	var sway := 0.0
	for i in range(2):
		var step: float = goliath[i]["step"]
		if step < 1.0:
			sway += sin(step * PI) * (1.0 if i == 0 else -1.0)
	body.position = Vector3(sway * 0.55, lift + (0.0 if dead else breath * 0.22) - absf(sway) * 0.35, 0)
	var lean := 0.38 if dead else (0.16 if hurt else (0.22 if attack in ["slam", "shock"] and attack_time > 1.2 and attack_time < 3.6 else 0.05))
	body.rotation.x = lerpf(body.rotation.x, lean, delta * 3.0)
	body.rotation.z = lerpf(body.rotation.z, sway * 0.07 + (float(int(hand_health[0] > 0) - int(hand_health[1] > 0)) * -0.14), delta * 4.0)
	# Head: bowed while asleep, tracking the player when awake.
	var nod := 0.9 if state == "dormant" else (0.7 if dead else breath * 0.04)
	var turn := 0.0
	if state == "fight" and game != null and is_instance_valid(game.player):
		var local := to_local(game.player.global_position)
		turn = clampf(atan2(local.x, maxf(local.z, 1.0)), -0.8, 0.8)
		nod = 0.35
	if hurt or state == "waking":
		nod = -0.45 + sin(clock * 17.0) * 0.05
		turn = sin(clock * 5.0) * 0.25
	head.rotation = head.rotation.lerp(Vector3(nod, turn, 0), delta * 3.5 if delta > 0.0 else 1.0)
	for i in range(arms.size()):
		_animate_arm(i, hurt, dead)
	_animate_goliath(delta)

func _animate_arm(i: int, hurt: bool, dead: bool) -> void:
	var arm: Dictionary = arms[i]
	var pair := i / 2
	var side: float = arm["side"]
	var rest: Vector3 = arm["rest"]
	var folded: Vector3 = arm["folded"]
	var wave := Vector3(sin(clock * 1.1 + i), cos(clock * 0.9 + i * 2.0), sin(clock * 1.4 + i * 0.7))
	# Pairs unfold one after another as it wakes.
	var open := clampf(unfold * 5.0 - pair, 0.0, 1.0)
	var goal := folded.lerp(rest + wave * (0.9 if pair < 2 else 0.6), smoothstep(0.0, 1.0, open))
	var curl := lerpf(1.3, 0.35 + wave.x * 0.3, open)
	if pair == 1 and phase == 1 and state == "fight" and attack != "swipe":
		# The cyanite arms hang ready as a shield in front of the chest.
		goal = goal.lerp(Vector3(side * 6.0, 13.5, 7.0), 0.5)
	if hurt:
		goal = rest + Vector3(side * 1.0, 3.0, -1.0) + wave * 3.0
		curl = 0.05
	if state == "waking" and open >= 1.0:
		goal = rest + Vector3(side * 2.0, 1.5 + sin(clock * 9.0 + i) * 0.4, 0.0)
		curl = 0.0
	if attack == "swipe" and pair == 1:
		var wind := smoothstep(0.0, 1.0, minf(attack_time / 0.9, 1.0))
		var through := smoothstep(0.0, 1.0, clampf((attack_time - 0.9) / 0.35, 0.0, 1.0))
		goal = rest.lerp(Vector3(side * 15.0, 9.0, -1.0), wind).lerp(Vector3(-side * 3.0, 3.0, 10.0), through)
		curl = 0.1
	if attack == "throw" and pair == 0 and i == attack_hand:
		if attack_time < 1.0:
			goal = rest.lerp(Vector3(side * 6.0, 22.0, -3.0), smoothstep(0.0, 1.0, attack_time))
			curl = 0.9
		else:
			goal = Vector3(side * 3.0, 14.0, 12.0)
			curl = 0.1
	if dead:
		goal = Vector3(side * (6.0 + pair), 7.0 - pair * 0.6, 4.0 - pair)
		curl = 0.8
	var end: Vector3 = arm["end"]
	var speed := 14.0 if attack != "" else 4.0
	var weight := minf(1.0, get_process_delta_time() * speed)
	_reach(arm, goal if clock == 0.0 else end.lerp(goal, weight), curl)

func _animate_goliath(delta: float) -> void:
	for i in range(2):
		var arm: Dictionary = goliath[i]
		var side: float = arm["side"]
		var home := to_global(Vector3(side * 9.0, 1.0, 4.2))
		home.y = 1.0
		var step: float = arm["step"]
		var foot: Vector3 = arm["foot"]
		var other_still: bool = float(goliath[1 - i]["step"]) >= 1.0
		var attacking: bool = (attack == "slam" and attack_hand == i) or attack == "shock" or planted[i] > 0.0
		# A hand lifts only while the other one is taking the weight.
		if step >= 1.0 and other_still and not attacking and state == "fight" and foot.distance_to(home) > 2.6:
			arm["from"] = foot
			arm["foot"] = home + (home - foot).limit_length(1.6)
			step = 0.0
		var spot: Vector3 = arm["foot"]
		if step < 1.0:
			step = minf(1.0, step + delta / (0.75 if hand_health[i] > 0 else 1.3))
			var from: Vector3 = arm["from"]
			spot = from.lerp(spot, smoothstep(0.0, 1.0, step)) + Vector3(0, sin(step * PI) * 3.2, 0)
			if step >= 1.0:
				sounds["boom"].play()
				level.quake(0.25)
				_burst(spot, Color(0.34, 0.31, 0.29), 0.35, 20, 5.0)
		arm["step"] = step
		var curl := 0.15
		if hand_health[i] <= 0 or state == "dead":
			spot = to_global(Vector3(side * 8.0, 0.8, 7.0))
			curl = 0.9
		elif attacking and (attack == "slam" or attack == "shock"):
			var reach := target + Vector3(side * 2.5 if attack == "shock" else 0.0, 1.1, 0)
			var high := foot.lerp(reach, 0.5) + Vector3(0, 15.0, 0)
			if attack_time < 1.35:
				spot = foot.lerp(high, smoothstep(0.0, 1.0, attack_time / 1.35))
				curl = 0.9
			elif attack_time < 1.6:
				spot = high.lerp(reach, (attack_time - 1.35) / 0.25)
			elif attack_time < 4.8:
				spot = reach
			else:
				spot = reach.lerp(foot, minf((attack_time - 4.8) / 0.6, 1.0))
		elif planted[i] > 0.0:
			spot = target + Vector3(0, 1.1, 0)
		if state == "dormant":
			spot = to_global(Vector3(side * 7.0, 1.0, 5.0))
			curl = 0.7
		var goal: Vector3 = body.transform.affine_inverse() * to_local(spot)
		_reach(arm, goal, curl)
		var wrist: Node3D = arm["wrist"]
		wrist.visible = phase >= 2 and planted[i] > 0.0 and hand_health[i] > 0
		if phase >= 2 and planted[i] > 0.0 and hand_health[i] > 0:
			wrist.global_position = (arm["hand"] as Node3D).global_position + Vector3(0, 0.5, 0)
		else:
			wrist.position = Vector3(0, -30, 0)

# ---------- each frame ----------

func _process(delta: float) -> void:
	if game == null or game.paused or game.survival_dead:
		return
	var player: CharacterBody3D = game.player
	var away := player.global_position - global_position
	away.y = 0.0
	flash = maxf(0.0, flash - delta * 2.0)
	flesh.set_shader_parameter("flash", flash)
	state_time = maxf(0.0, state_time - delta)
	match state:
		"dormant":
			if player.global_position.z < 38.0 and player.is_physics_processing():
				_wake()
		"waking":
			unfold = minf(1.0, unfold + delta / 4.5)
			rotation.y = lerp_angle(rotation.y, atan2(away.x, away.z), delta)
			if state_time <= 0.0:
				_wake_now()
				sounds["roar"].play()
		"stagger":
			if state_time <= 0.0:
				state = "fight"
		"fight":
			if attack == "":
				rotation.y = lerp_angle(rotation.y, atan2(away.x, away.z), delta * 1.3)
				var speed: float = [2.3, 3.0, 1.9][phase - 1] * DIFFICULTY.value("pace")
				if away.length() > STOP:
					position += away.normalized() * speed * delta
					var flat := Vector2(position.x, position.z).limit_length(46.0)
					position = Vector3(flat.x, 0.0, flat.y)
				cooldown -= delta * DIFFICULTY.value("pace")
				if cooldown <= 0.0:
					_choose_attack(away.length())
			else:
				_run_attack(delta * DIFFICULTY.value("pace"))
	for i in range(2):
		planted[i] = maxf(0.0, planted[i] - delta)
	if ring_radius > 0.0:
		var before := ring_radius
		ring_radius += delta * 15.0
		ring.scale = Vector3(ring_radius, 1.0, ring_radius)
		var distance := Vector2(player.global_position.x - ring.position.x, player.global_position.z - ring.position.z).length()
		if before < distance and ring_radius >= distance and player.global_position.y < 0.45:
			game._damage(20.0, "Caught in the shockwave")
			game._set_status_message("THE SHOCKWAVE HIT YOU. JUMP NEXT TIME")
		if ring_radius > 30.0:
			ring_radius = -1.0
			ring.hide()
	# Keep the player out of the torso.
	if state != "dead" and away.length() < 3.6:
		player.global_position += away.normalized() * (3.6 - away.length())
	_animate(delta)
