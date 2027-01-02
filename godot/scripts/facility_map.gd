extends Node3D

var surface_shader: Shader
var preset := "Balanced"
var brightness := 1.0
var pending_boxes: Array = []

func build(shader: Shader, graphics_preset: String, light_brightness: float) -> void:
	surface_shader = shader
	preset = graphics_preset
	brightness = light_brightness
	_build_materials()
	_build_central_spine()
	_build_side_wings()
	_build_room_furnishings()
	add_child(preload("res://scripts/facility_detail.gd").new())
	_build_lighting()
	# Yield between batches so Android can render and process input.
	for i in range(pending_boxes.size()):
		var item: Array = pending_boxes[i]
		_create_box(item[0], item[1], item[2], item[3], item[4], item[5])
		if i % 32 == 31:
			await get_tree().process_frame
	pending_boxes.clear()

var concrete: Material
var dark_metal: Material
var trim: Material
var indicator: Material
var glass: Material
var floor_mat: Material

func _mat(color: Color, metallic: float, roughness: float, glow := Color.BLACK, kind := "panel", scale := 0.4) -> Material:
	var material := ShaderMaterial.new()
	material.shader = surface_shader
	material.set_shader_parameter("detail_tex", preload("res://scripts/textures.gd").surface(kind))
	material.set_shader_parameter("tex_scale", scale)
	material.set_shader_parameter("base_color", Color(color.r * 2.0, color.g * 2.0, color.b * 2.0))
	material.set_shader_parameter("metalness", metallic)
	material.set_shader_parameter("surface_roughness", roughness)
	material.set_shader_parameter("glow_color", glow)
	return material

func _build_materials() -> void:
	concrete = _mat(Color(0.125, 0.14, 0.135), 0.1, 0.85, Color.BLACK, "wall", 0.3)
	floor_mat = _mat(Color(0.075, 0.08, 0.085), 0.35, 0.42, Color.BLACK, "plate", 0.5)
	dark_metal = _mat(Color(0.022, 0.035, 0.045), 0.72, 0.34)
	trim = _mat(Color(0.13, 0.14, 0.15), 0.62, 0.38)
	indicator = _mat(Color(0.14, 0.17, 0.18), 0.1, 0.5, Color(0.22, 0.27, 0.3))
	glass = _mat(Color(0.07, 0.1, 0.11), 0.48, 0.24, Color(0.01, 0.025, 0.03))

func _box(parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material, solid := false) -> void:
	pending_boxes.append([parent, label, size, pos, material, solid])

func _create_box(parent: Node3D, label: String, size: Vector3, pos: Vector3, material: Material, solid: bool) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)

func _in_doorway(z: float) -> bool:
	for center in [29.0, 11.0, -9.0, -27.0, -45.0, -67.0, -85.0, -103.0, -121.0, -139.0, -157.0]:
		if absf(z - float(center)) < 1.8:
			return true
	return false

func _room_shell(center_x: float, center_z: float, room_name: String, width := 14.0, depth := 16.0) -> void:
	var left := center_x - width * 0.5
	var right := center_x + width * 0.5
	var front := center_z + depth * 0.5
	var back := center_z - depth * 0.5
	var inward_x := right if center_x < 0.0 else left
	var outward_x := left if center_x < 0.0 else right
	_box(self, room_name + "_Floor", Vector3(width, 0.3, depth), Vector3(center_x, -0.2, center_z), floor_mat, true)
	_box(self, room_name + "_Ceiling", Vector3(width, 0.25, depth), Vector3(center_x, 4.75, center_z), dark_metal)
	_box(self, room_name + "_OuterWall", Vector3(0.28, 5.0, depth), Vector3(outward_x, 2.3, center_z), concrete, true)
	_box(self, room_name + "_BackWall", Vector3(width, 5.0, 0.28), Vector3(center_x, 2.3, back), concrete, true)
	_box(self, room_name + "_FrontWall", Vector3(width, 5.0, 0.28), Vector3(center_x, 2.3, front), concrete, true)
	# Open a proper doorway in the wall facing the central spine.
	# Floor across the threshold, so there is no gap between corridor and room.
	_box(self, room_name + "_Threshold", Vector3(0.9, 0.3, 3.0), Vector3(-4.25 if center_x < 0.0 else 4.25, -0.2, center_z), floor_mat, true)
	_box(self, room_name + "_DoorLintel", Vector3(0.28, 1.25, 3.0), Vector3(inward_x, 4.15, center_z), trim)
	_box(self, room_name + "_DoorNear", Vector3(0.28, 3.75, maxf(0.5, (depth - 3.0) * 0.5)), Vector3(inward_x, 1.875, center_z + (depth + 3.0) * 0.25), concrete, true)
	_box(self, room_name + "_DoorFar", Vector3(0.28, 3.75, maxf(0.5, (depth - 3.0) * 0.5)), Vector3(inward_x, 1.875, center_z - (depth + 3.0) * 0.25), concrete, true)
	_box(self, room_name + "_Sign", Vector3(0.08, 0.42, 2.8), Vector3(inward_x + (0.18 if center_x < 0.0 else -0.18), 3.45, center_z), dark_metal)
	_box(self, room_name + "_SignGlow", Vector3(0.04, 0.045, 1.8), Vector3(inward_x + (0.13 if center_x < 0.0 else -0.13), 3.48, center_z), indicator)

func _build_central_spine() -> void:
	# Split into lengths so every part of the corridor gets its own lights.
	for i in range(15):
		var middle := 47.5 - i * 15.0
		_box(self, "SpineFloor_%d" % i, Vector3(8.0, 0.3, 15.0), Vector3(0, -0.2, middle), floor_mat, true)
		_box(self, "SpineCeiling_%d" % i, Vector3(8.0, 0.25, 15.0), Vector3(0, 4.75, middle), dark_metal)
	# One 3 m opening per room, plus a closed end wall.
	var wall_sections := [[36.0, 30.5], [27.5, 12.5], [9.5, -7.5], [-10.5, -25.5], [-28.5, -43.5], [-46.5, -65.5], [-68.5, -83.5], [-86.5, -101.5], [-104.5, -119.5], [-122.5, -137.5], [-140.5, -155.5], [-158.5, -170.5]]
	for section in wall_sections:
		var middle: float = (float(section[0]) + float(section[1])) * 0.5
		var length: float = absf(float(section[0]) - float(section[1]))
		_box(self, "SpineLeftWall_%s" % str(section[0]), Vector3(0.3, 5.0, length), Vector3(-4, 2.3, middle), concrete, true)
		_box(self, "SpineRightWall_%s" % str(section[0]), Vector3(0.3, 5.0, length), Vector3(4, 2.3, middle), concrete, true)
	for i in range(42):
		var z := -i * 4.0 - 2.0
		if _in_doorway(z):
			continue
		_box(self, "SpineRibL_%02d" % i, Vector3(0.18, 4.8, 0.3), Vector3(-3.78, 2.25, z), trim)
		_box(self, "SpineRibR_%02d" % i, Vector3(0.18, 4.8, 0.3), Vector3(3.78, 2.25, z), trim)
		_box(self, "SpineCeilingPanel_%02d" % i, Vector3(2.2, 0.1, 1.4), Vector3(0, 4.57, z), dark_metal)
		_box(self, "SpineLight_%02d" % i, Vector3(0.12, 0.06, 2.0), Vector3(0, 4.42, z), indicator)

func _build_side_wings() -> void:
	# Three large functional spaces branch off each side of the main corridor.
	var rooms := [
		[-11.5, -9.0, "WEST_SECURITY"],
		[11.5, -9.0, "EAST_OBSERVATION"],
		[-11.5, -27.0, "WEST_MEDICAL"],
		[11.5, -27.0, "EAST_LAB"],
		[-11.5, -45.0, "WEST_STORAGE"],
		[11.5, -45.0, "EAST_CONTAINMENT"],
		[-11.5, 11.0, "WEST_INTAKE"],
		[11.5, 11.0, "EAST_BRIEFING"],
		[-11.5, 29.0, "WEST_EQUIPMENT"],
		[11.5, 29.0, "EAST_MAINTENANCE"],
		[-11.5, -67.0, "WEST_ARCHIVES"],
		[11.5, -67.0, "EAST_POWER_PLANT"],
		[-11.5, -85.0, "WEST_DECONTAMINATION"],
		[11.5, -85.0, "EAST_SPECIMEN_STORAGE"],
		[-11.5, -103.0, "WEST_SERVER_HALL"],
		[11.5, -103.0, "EAST_CANTEEN"],
		[-11.5, -121.0, "WEST_DORMITORY"],
		[11.5, -121.0, "EAST_SURGERY"],
		[-11.5, -139.0, "WEST_DARKROOM"],
		[11.5, -139.0, "EAST_GROWTH_LAB"],
		[-11.5, -157.0, "WEST_LOADING_BAY"],
		[11.5, -157.0, "EAST_CORE_TESTING"]
	]
	for room in rooms:
		_room_shell(float(room[0]), float(room[1]), str(room[2]))
		var x: float = signf(float(room[0])) * 4.3
		_box(self, str(room[2]) + "_FloorJoin", Vector3(0.7, 0.3, 16.0), Vector3(x, -0.2, float(room[1])), floor_mat, true)
		_box(self, str(room[2]) + "_CeilingJoin", Vector3(0.7, 0.25, 16.0), Vector3(x, 4.75, float(room[1])), dark_metal)
		var room_light := OmniLight3D.new()
		room_light.position = Vector3(float(room[0]), 3.9, float(room[1]))
		room_light.light_color = Color(0.75, 0.72, 0.65)
		room_light.light_energy = 0.55 * brightness
		room_light.omni_range = 12.0
		add_child(room_light)

func _build_room_furnishings() -> void:
	_build_deep_rooms()
	# Security checkpoint: desks, equipment racks and a lit status wall.
	_box(self, "SecurityDesk", Vector3(4.0, 0.95, 1.0), Vector3(-10.0, 0.45, -7.0), dark_metal)
	_box(self, "SecurityDeskTop", Vector3(4.1, 0.1, 1.1), Vector3(-10.0, 0.98, -7.0), trim)
	for i in range(3):
		_box(self, "SecurityMonitor_%d" % i, Vector3(0.82, 0.58, 0.08), Vector3(-11.1 + i * 1.1, 1.65, -7.2), indicator)
	# Observation room: raised platform and a broad reinforced viewing panel.
	_box(self, "ObservationPlatform", Vector3(5.8, 0.35, 2.6), Vector3(9.5, 0.0, -7.0), trim)
	_box(self, "ObservationGlass", Vector3(7.8, 2.7, 0.12), Vector3(9.5, 2.45, -14.75), glass)
	for i in range(4):
		_box(self, "ObservationFrame_%d" % i, Vector3(0.12, 3.0, 0.18), Vector3(6.0 + i * 2.3, 2.45, -14.65), dark_metal)
	# Medical room: beds and wall-mounted cabinets.
	for i in range(2):
		var x := -11.3 + i * 3.2
		_box(self, "MedicalBed_%d" % i, Vector3(1.25, 0.38, 3.0), Vector3(x, 0.45, -27.0), dark_metal)
		_box(self, "MedicalMattress_%d" % i, Vector3(1.18, 0.16, 2.8), Vector3(x, 0.72, -27.0), concrete)
		_box(self, "MedicalCabinet_%d" % i, Vector3(1.0, 1.8, 0.55), Vector3(x, 1.0, -32.0), trim)
	# Research lab: benches, sample cases and equipment.
	for i in range(3):
		var x := 7.0 + i * 2.5
		_box(self, "LabBench_%d" % i, Vector3(1.6, 0.9, 3.8), Vector3(x, 0.45, -27.0), dark_metal)
		_box(self, "LabBenchTop_%d" % i, Vector3(1.65, 0.08, 3.85), Vector3(x, 0.94, -27.0), trim)
		_box(self, "LabSampleCase_%d" % i, Vector3(0.72, 0.62, 0.72), Vector3(x, 1.3, -26.4), glass)
	# Storage: shelves and crates.
	for row in range(2):
		for i in range(3):
			var x := -12.0 + i * 2.4
			var z := -43.0 - row * 4.0
			_box(self, "StorageShelf_%d_%d" % [row, i], Vector3(1.8, 2.2, 0.65), Vector3(x, 1.1, z), dark_metal)
			for level in range(3):
				_box(self, "StorageCrate_%d_%d_%d" % [row, i, level], Vector3(0.58, 0.52, 0.58), Vector3(x, 0.45 + level * 0.58, z - 0.38), concrete)
	# Containment: reinforced pod silhouettes behind the glass.
	for i in range(3):
		var x := 7.0 + i * 2.5
		_box(self, "ContainmentPod_%d" % i, Vector3(1.45, 3.2, 1.3), Vector3(x, 1.6, -45.0), dark_metal)
		_box(self, "ContainmentPodGlow_%d" % i, Vector3(0.9, 2.5, 0.08), Vector3(x, 1.7, -44.3), indicator)
	# Rear spawn wing: intake reception, briefing bay, equipment storage and maintenance.
	_box(self, "IntakeReceptionDesk", Vector3(3.8, 1.0, 1.1), Vector3(-9.5, 0.5, 11.0), dark_metal)
	_box(self, "IntakeReceptionTop", Vector3(4.0, 0.12, 1.2), Vector3(-9.5, 1.06, 11.0), trim)
	for i in range(3):
		_box(self, "IntakeScreen_%d" % i, Vector3(0.72, 0.52, 0.08), Vector3(-10.6 + i * 1.1, 1.55, 10.5), indicator)
	for i in range(3):
		_box(self, "BriefingSeat_%d" % i, Vector3(1.35, 0.65, 1.2), Vector3(7.0 + i * 2.4, 0.35, 10.0), dark_metal)
	_box(self, "BriefingTable", Vector3(5.8, 0.18, 2.0), Vector3(9.5, 0.85, 12.5), trim)
	_box(self, "BriefingDisplay", Vector3(5.2, 2.5, 0.12), Vector3(9.5, 2.55, 16.65), glass)
	for row in range(2):
		for i in range(3):
			var x := -12.0 + i * 2.4
			var z := 27.0 + row * 3.0
			_box(self, "RearStorageRack_%d_%d" % [row, i], Vector3(1.7, 2.5, 0.65), Vector3(x, 1.25, z), dark_metal)
			for level in range(3):
				_box(self, "RearStorageCrate_%d_%d_%d" % [row, i, level], Vector3(0.58, 0.52, 0.58), Vector3(x, 0.4 + level * 0.62, z - 0.4), concrete)
	for i in range(4):
		_box(self, "RearPipe_%d" % i, Vector3(0.18, 0.18, 34.0), Vector3(-2.7 + i * 1.8, 4.35, 22.0), trim)
	_box(self, "SpawnDirectionSign", Vector3(0.08, 0.5, 2.4), Vector3(0.0, 3.5, 3.8), dark_metal)
	_box(self, "SpawnDirectionGlow", Vector3(0.04, 0.05, 1.5), Vector3(0.0, 3.5, 3.72), indicator)

	# Small floor-level cable channels and repeated wall warning panels.
	for i in range(12):
		var z := -i * 5.0 - 2.5
		_box(self, "LeftCableChannel_%d" % i, Vector3(0.18, 0.22, 2.8), Vector3(-3.65, 0.05, z), dark_metal)
		_box(self, "RightCableChannel_%d" % i, Vector3(0.18, 0.22, 2.8), Vector3(3.65, 0.05, z), dark_metal)
		if not _in_doorway(z):
			_box(self, "WarningPanel_%d" % i, Vector3(0.06, 0.5, 0.9), Vector3(-3.78, 2.7, z), indicator)


	# New deep-wing spaces: archive stacks, generator hardware, wash-down frames and specimen lockers.
	for row in range(3):
		for shelf in range(3):
			var ax := -12.4 + float(shelf) * 2.8
			var az := -63.0 - float(row) * 3.2
			_box(self, "ArchiveRack_%d_%d" % [row, shelf], Vector3(1.9, 3.1, 0.55), Vector3(ax, 1.55, az), dark_metal)
			for level in range(4):
				_box(self, "ArchiveDrawer_%d_%d_%d" % [row, shelf, level], Vector3(1.55, 0.48, 0.62), Vector3(ax, 0.48 + float(level) * 0.72, az + 0.3), trim)
	for i in range(4):
		var px := 7.0 + float(i) * 1.7
		_box(self, "PowerGenerator_%d" % i, Vector3(1.25, 3.0, 1.4), Vector3(px, 1.5, -67.0), dark_metal)
		_box(self, "GeneratorWarning_%d" % i, Vector3(0.8, 0.08, 0.08), Vector3(px, 2.2, -66.25), indicator)
		_box(self, "PowerCable_%d" % i, Vector3(0.18, 0.18, 5.0), Vector3(px, 3.8, -76.0), trim)
	for i in range(3):
		var dx := -12.0 + float(i) * 2.5
		_box(self, "DeconFrame_%d" % i, Vector3(1.9, 3.4, 0.22), Vector3(dx, 1.7, -85.0), trim)
		_box(self, "DeconPanel_%d" % i, Vector3(1.3, 2.6, 0.08), Vector3(dx, 1.7, -84.82), glass)
	for i in range(4):
		var sx := 7.0 + float(i) * 1.65
		_box(self, "SpecimenLocker_%d" % i, Vector3(1.25, 3.3, 1.1), Vector3(sx, 1.65, -85.0), dark_metal)
		_box(self, "SpecimenWindow_%d" % i, Vector3(0.82, 2.1, 0.08), Vector3(sx, 1.8, -84.42), glass)

func _build_deep_rooms() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 903
	for i in range(4):
		var z := -103.0 - i * 18.0
		for side in [-1.0, 1.0]:
			var x: float = float(side) * 11.5
			var id := "Deep_%d_%d" % [i, int(side) + 1]
			match (i * 2 + int(side > 0.0)) % 4:
				0: # Server racks
					for k in range(8):
						var pos := Vector3(x - 3.0 + (k % 4) * 2.0, 1.5, z - 3.5 + (k / 4) * 7.0)
						_box(self, id + "_Rack%d" % k, Vector3(1.0, 3.0, 1.4), pos, dark_metal, true)
						_box(self, id + "_RackLed%d" % k, Vector3(0.7, 0.04, 0.04), pos + Vector3(0, 0.8, 0.72), indicator)
				1: # Long tables and benches
					for k in range(3):
						var tz := z - 4.5 + k * 4.5
						_box(self, id + "_Table%d" % k, Vector3(6.0, 0.12, 1.3), Vector3(x, 0.9, tz), trim, true)
						_box(self, id + "_Leg%d" % k, Vector3(5.4, 0.85, 0.15), Vector3(x, 0.42, tz), dark_metal)
						_box(self, id + "_Bench%d" % k, Vector3(6.0, 0.12, 0.45), Vector3(x, 0.5, tz + 1.1), dark_metal, true)
				2: # Bunks
					for k in range(6):
						var pos := Vector3(x - 3.6 + (k % 3) * 3.6, 0.5, z - 4.0 + (k / 3) * 8.0)
						for level in range(2):
							_box(self, id + "_Bunk%d_%d" % [k, level], Vector3(1.3, 0.22, 2.6), pos + Vector3(0, level * 1.3, 0), concrete, level == 0)
						_box(self, id + "_Post%d" % k, Vector3(0.12, 2.4, 0.12), pos + Vector3(0.65, 0.7, 1.3), trim)
				_: # Stacked cargo
					for k in range(22):
						var size := rng.randf_range(0.7, 1.4)
						var pos := Vector3(x + rng.randf_range(-4.5, 4.5), size * 0.5 - 0.05, z + rng.randf_range(-5.5, 5.5))
						_box(self, id + "_Cargo%d" % k, Vector3(size, size, size), pos, trim if k % 3 == 0 else concrete, true)

func _build_lighting() -> void:
	var light_positions := [-7.0, -17.0, -27.0, -37.0, -47.0, -57.0, -67.0, -77.0, -87.0, -97.0, -107.0, -117.0, -127.0, -137.0, -147.0, -157.0, -166.0]
	var step := 2 if preset == "Battery Saver" else 1
	for i in range(0, light_positions.size(), step):
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 3.9, light_positions[i])
		lamp.light_color = Color(0.82, 0.85, 0.9)
		lamp.light_energy = 0.42 * brightness
		lamp.omni_range = 9.0
		lamp.shadow_enabled = false
		add_child(lamp)
	# The new deep wing has its own low amber work lights.
	var archive_light := OmniLight3D.new()
	archive_light.position = Vector3(-9.5, 3.8, -67.0)
	archive_light.light_color = Color(0.75, 0.8, 0.85)
	archive_light.light_energy = 0.38 * brightness
	archive_light.omni_range = 8.0
	add_child(archive_light)
	var power_light := OmniLight3D.new()
	power_light.position = Vector3(9.5, 3.8, -85.0)
	power_light.light_color = Color(0.78, 0.82, 0.86)
	power_light.light_energy = 0.46 * brightness
	power_light.omni_range = 8.0
	add_child(power_light)
	# A warmer light in the medical wing makes rooms visually distinct.
	var medical_light := OmniLight3D.new()
	medical_light.position = Vector3(-9.5, 3.8, -27.0)
	medical_light.light_color = Color(0.85, 0.9, 0.9)
	medical_light.light_energy = 0.42 * brightness
	medical_light.omni_range = 8.0
	add_child(medical_light)

	# Dim lamps for the two rear room pairs.
	for x in [-9.5, 9.5]:
		for z in [11.0, 29.0]:
			var rear := OmniLight3D.new()
			rear.position = Vector3(x, 3.8, z)
			rear.light_color = Color(0.82, 0.85, 0.9)
			rear.light_energy = 0.4 * brightness
			rear.omni_range = 8.0
			add_child(rear)
