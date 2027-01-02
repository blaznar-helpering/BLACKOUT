extends Node3D
# A flying arrow, or the crescent of energy thrown by the cyanite blade.

var game: Node3D
var velocity := Vector3.ZERO
var damage := 1
var energy := false
var heals := 0.0
var life := 4.0
var stuck := false
var seek := false

static func fire(owner_game: Node3D, power: int, glow: Color, blast: bool, heal := 0.0) -> Node3D:
	var camera: Camera3D = owner_game.player.camera
	var ahead := -camera.global_transform.basis.z
	var shot: Node3D = load("res://scripts/arrow.gd").new()
	shot.game = owner_game
	shot.damage = power
	shot.energy = blast
	shot.heals = heal
	shot.velocity = ahead * (38.0 if blast else 62.0)
	shot._build(glow)
	owner_game.add_child(shot)
	shot.global_position = camera.global_position + ahead * 0.8 - camera.global_transform.basis.y * 0.12
	shot.look_at(shot.global_position + ahead)
	return shot

func _build(glow: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = glow if glow != Color.BLACK else Color(0.5, 0.36, 0.2)
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
		material.emission_energy_multiplier = 2.5
	var node := MeshInstance3D.new()
	if energy:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.75
		ring.outer_radius = 0.95
		node.mesh = ring
		node.scale = Vector3(1.0, 1.0, 0.25)
		node.rotation.z = 0.3
	else:
		var shaft := BoxMesh.new()
		shaft.size = Vector3(0.035, 0.035, 0.9)
		node.mesh = shaft
	node.material_override = material
	add_child(node)
	if glow != Color.BLACK:
		var light := OmniLight3D.new()
		light.light_color = glow
		light.omni_range = 7.0 if energy else 3.5
		light.light_energy = 2.0
		add_child(light)

func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if stuck:
		return
	var from := global_position
	if not energy:
		velocity.y -= 6.0 * delta
	var to := from + velocity * delta
	var boss: Node3D = game.levels.boss if game.levels != null else null
	if seek and boss != null and life < 3.75:
		var goal: Vector3 = boss.weak_point()
		if goal != Vector3.INF:
			velocity = velocity.lerp((goal - from).normalized() * 40.0, minf(1.0, delta * 7.0))
			to = from + velocity * delta
	if boss != null and boss.projectile_hit(from, to, damage):
		if heals > 0.0:
			game._set_health(game.health + heals)
		queue_free()
		return
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [game.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit["position"]
		stuck = true
		life = 0.15 if energy else minf(life, 2.5)
		return
	global_position = to
