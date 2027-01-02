extends RefCounted
# Pushable crates, barrels and choppable logs.

static func spawn(parent: Node3D, pos: Vector3, barrel: bool, color: Color) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.position = pos
	body.mass = 8.0
	var shape := CollisionShape3D.new()
	var mesh := MeshInstance3D.new()
	if barrel:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.35
		cylinder.height = 0.9
		shape.shape = cylinder
		var cylinder_mesh := CylinderMesh.new()
		cylinder_mesh.top_radius = 0.35
		cylinder_mesh.bottom_radius = 0.35
		cylinder_mesh.height = 0.9
		mesh.mesh = cylinder_mesh
	else:
		var box := BoxShape3D.new()
		box.size = Vector3(0.7, 0.7, 0.7)
		shape.shape = box
		var box_mesh := BoxMesh.new()
		box_mesh.size = box.size
		mesh.mesh = box_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material_override = material
	body.add_child(shape)
	body.add_child(mesh)
	parent.add_child(body)
	return body
