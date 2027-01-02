extends RefCounted
# Every item in the game, its recipe, and a small drawn icon for each.

const MODELS := preload("res://scripts/models.gd")

const DATA := {
	"stone_axe": ["Stone axe", "tool", "Chops trees without hurting your hands. +2 timber."],
	"stone_pickaxe": ["Stone pickaxe", "tool", "Breaks ore rocks."],
	"stone_knife": ["Flint knife", "tool", "More food from bushes. Skins hide from traps."],
	"stone_spear": ["Stone spear", "tool", "Spear fish straight out of the water."],
	"stone_sword": ["Stone sword", "tool", "A paddle set with sharp stone teeth."],
	"hatchet": ["Iron hatchet", "tool", "+3 timber. Fells a dead tree in one swing."],
	"pickaxe": ["Iron pickaxe", "tool", "Breaks ore rocks, with more scrap."],
	"knife": ["Steel knife", "tool", "Even more food from bushes. Skins hide."],
	"spear": ["Iron spear", "tool", "A longer reach into the water."],
	"sword": ["Steel sword", "tool", "Twice the damage of stone."],
	"hammer": ["Hammer", "tool", "Building costs 1 less timber."],
	"fishing_rod": ["Fishing rod", "tool", "Fish at a pond or the lake."],
	"bow": ["Hunting bow", "tool", "Hold it and press ATTACK to shoot. Needs arrows."],
	"longbow": ["Longbow", "tool", "Double damage."],
	"cyan_bow": ["Cyanite bow", "tool", "Triple damage. ABILITY: Cyan Storm, arrows that hunt."],
	"red_bow": ["Orishanite bow", "tool", "Hits heal you. ABILITY: Blood Surge."],
	"cyan_blade": ["Cyanite blade", "tool", "Swings throw energy. ABILITY: Cyan Storm."],
	"red_blade": ["Orishanite cleaver", "tool", "Hits heal you. ABILITY: Blood Surge."],
	"hide_hood": ["Hide hood", "gear", "Blocks 5%."],
	"hide_jerkin": ["Hide jerkin", "gear", "Blocks 10%."],
	"hide_gloves": ["Hide gloves", "gear", "Blocks 4%."],
	"hide_boots": ["Hide boots", "gear", "Blocks 4%. Softer landings."],
	"helmet": ["Scrap helmet", "gear", "Blocks 12%."],
	"vest": ["Plated vest", "gear", "Blocks 22%."],
	"gauntlets": ["Iron gauntlets", "gear", "Blocks 8%."],
	"boots": ["Padded boots", "gear", "Blocks 8%. Softer landings."],
	"cyan_helmet": ["Cyanite helm", "gear", "Blocks 15%. Full set: run faster and never tire."],
	"cyan_plate": ["Cyanite plate", "gear", "Blocks 35%. Full set: run faster and never tire."],
	"cyan_gauntlets": ["Cyanite gauntlets", "gear", "Blocks 12%. Full set: run faster and never tire."],
	"cyan_boots": ["Cyanite greaves", "gear", "Blocks 12%. Full set: run faster and never tire."],
	"red_helmet": ["Orishanite helm", "gear", "Blocks 13%. Full set: cheat death once."],
	"red_mail": ["Orishanite mail", "gear", "Blocks 30% and slowly heals. Full set: cheat death once."],
	"red_gauntlets": ["Orishanite gauntlets", "gear", "Blocks 10%. Full set: cheat death once."],
	"red_boots": ["Orishanite greaves", "gear", "Blocks 10%. Full set: cheat death once."],
	"arrow": ["Arrows", "material", "Ammunition for any bow."],
	"cyanite": ["Cyanite ore", "material", "From the Colossus. Cold and blue."],
	"orishanite": ["Orishanite ore", "material", "From the Colossus. Warm and crimson."],
	"bandage": ["Bandage", "food", "Restores 35 health."],
	"boiled_water": ["Boiled water", "food", "Safe to drink. +30 water."],
	"cooked_fish": ["Cooked fish", "food", "+40 food."],
	"cooked_meat": ["Cooked meat", "food", "+35 food."],
	"raw_fish": ["Raw fish", "food", "+10 food. May make you sick."],
	"raw_meat": ["Raw meat", "food", "+10 food. May make you sick."],
	"timber": ["Timber", "material", "From trees."],
	"stone": ["Stone", "material", "Loose rubble, or ore rocks with a pickaxe."],
	"scrap": ["Scrap metal", "material", "From supply crates and ore rocks."],
	"cloth": ["Cloth", "material", "From supply crates."],
	"hide": ["Hide", "material", "Check traps while holding a knife."],
	"security_keycard": ["Security keycard", "key", "Opens the facility blast door."],
	"core_a": ["Core part I", "key", "One third of the door's power core."],
	"core_b": ["Core part II", "key", "One third of the door's power core."],
	"core_c": ["Core part III", "key", "One third of the door's power core."],
}
const RECIPES := {
	"stone_axe": {"timber": 2, "stone": 2},
	"stone_pickaxe": {"timber": 2, "stone": 3},
	"stone_knife": {"stone": 2},
	"stone_spear": {"timber": 3, "stone": 1},
	"stone_sword": {"timber": 2, "stone": 4},
	"hatchet": {"timber": 2, "scrap": 2},
	"pickaxe": {"timber": 3, "scrap": 3},
	"knife": {"scrap": 2, "cloth": 1},
	"spear": {"timber": 3, "scrap": 2},
	"sword": {"timber": 1, "scrap": 5},
	"hammer": {"timber": 2, "scrap": 2},
	"fishing_rod": {"timber": 3},
	"bow": {"timber": 4, "cloth": 1},
	"longbow": {"bow": 1, "timber": 6, "scrap": 3},
	"cyan_bow": {"longbow": 1, "cyanite": 5},
	"red_bow": {"longbow": 1, "orishanite": 5},
	"cyan_blade": {"cyanite": 6, "scrap": 2},
	"red_blade": {"orishanite": 6, "scrap": 2},
	"arrow": {"timber": 1, "stone": 1},
	"bandage": {"cloth": 2},
	"hide_hood": {"hide": 1},
	"hide_jerkin": {"hide": 2},
	"hide_gloves": {"hide": 1},
	"hide_boots": {"hide": 1},
	"helmet": {"scrap": 4, "cloth": 1},
	"vest": {"hide": 3, "scrap": 3},
	"gauntlets": {"hide": 2, "scrap": 1},
	"boots": {"hide": 2, "cloth": 1},
	"cyan_helmet": {"cyanite": 3},
	"cyan_plate": {"cyanite": 5, "scrap": 2},
	"cyan_gauntlets": {"cyanite": 2},
	"cyan_boots": {"cyanite": 2},
	"red_helmet": {"orishanite": 3},
	"red_mail": {"orishanite": 5, "scrap": 2},
	"red_gauntlets": {"orishanite": 2},
	"red_boots": {"orishanite": 2},
}
const OUTPUT := {"arrow": 5}
const BOWS := {"bow": [1, Color.BLACK, 0.0], "longbow": [2, Color.BLACK, 0.0], "cyan_bow": [3, Color(0.2, 0.6, 1.0), 0.0], "red_bow": [2, Color(1.0, 0.1, 0.12), 6.0]}
# Damage to the Colossus and seconds between swings. Fists are "".
const MELEE := {"": [0, 0.42], "stone_axe": [1, 0.75], "stone_pickaxe": [1, 0.8], "stone_knife": [1, 0.35], "stone_spear": [1, 0.6], "stone_sword": [1, 0.5], "hatchet": [2, 0.65], "pickaxe": [1, 0.72], "knife": [1, 0.3], "spear": [2, 0.55], "sword": [2, 0.45], "hammer": [2, 0.85], "fishing_rod": [0, 0.8], "cyan_blade": [3, 0.55], "red_blade": [3, 0.7]}
const ABILITIES := {"cyan_blade": "STORM", "cyan_bow": "STORM", "red_blade": "SURGE", "red_bow": "SURGE"}
const ARMOR := {"hide_hood": 0.05, "hide_jerkin": 0.1, "hide_gloves": 0.04, "hide_boots": 0.04, "helmet": 0.12, "vest": 0.22, "gauntlets": 0.08, "boots": 0.08, "cyan_helmet": 0.15, "cyan_plate": 0.35, "cyan_gauntlets": 0.12, "cyan_boots": 0.12, "red_helmet": 0.13, "red_mail": 0.3, "red_gauntlets": 0.1, "red_boots": 0.1}
const KINDS := {"axe": ["stone_axe", "hatchet"], "pickaxe": ["stone_pickaxe", "pickaxe"], "knife": ["stone_knife", "knife"], "spear": ["stone_spear", "spear"]}

static func is_kind(id: String, kind: String) -> bool:
	return KINDS[kind].has(id)

static func slot(id: String) -> String:
	for key in MODELS.SLOTS:
		if MODELS.SLOTS[key].has(id):
			return key
	return ""

static func title(id: String) -> String:
	return str(DATA[id][0]) if DATA.has(id) else id.capitalize()

static func category(id: String) -> String:
	return str(DATA[id][1]) if DATA.has(id) else "material"

# Renders an item's 3D model once into a small picture.
static var pictures := {}

static func picture(id: String) -> Texture2D:
	if pictures.has(id) and is_instance_valid(pictures[id]):
		return (pictures[id] as SubViewport).get_texture()
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.57, 0.65)
	world.environment = environment
	view.add_child(world)
	for entry in [[Vector3(-0.7, -0.5, 0.0), 1.5, Color(1.0, 0.95, 0.88)], [Vector3(0.3, 2.4, 0.0), 0.8, Color(0.6, 0.75, 1.0)]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = entry[0]
		sun.light_energy = entry[1]
		sun.light_color = entry[2]
		view.add_child(sun)
	var tilt := Node3D.new()
	var turn := Node3D.new()
	var model := MODELS.build(id)
	turn.add_child(model)
	tilt.add_child(turn)
	view.add_child(tilt)
	var upright := slot(id) != "" or id in ["boiled_water", "cyanite", "orishanite", "core_a", "core_b", "core_c"]
	# Items lie side-on to the camera; long ones run corner to corner.
	turn.rotation = Vector3(0, -PI * 0.5 + 0.35, 0)
	if slot(id) != "":
		turn.rotation = Vector3(0.22, PI - 0.5, 0)
	elif not upright:
		tilt.rotation.z = -0.75 if DATA.has(id) and category(id) == "tool" else -0.15
	var bounds := _bounds(model, turn.transform if tilt.rotation == Vector3.ZERO else tilt.transform * turn.transform, AABB())
	tilt.position = -bounds.get_center()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(maxf(bounds.size.x, bounds.size.y) * 1.1, 0.05)
	camera.position = Vector3(0, 0, 4)
	view.add_child(camera)
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(view)
	pictures[id] = view
	return view.get_texture()

static func _bounds(node: Node3D, frame: Transform3D, found: AABB) -> AABB:
	if node is MeshInstance3D:
		var own: AABB = frame * (node as MeshInstance3D).mesh.get_aabb()
		found = own if found.size == Vector3.ZERO else found.merge(own)
	for child in node.get_children():
		found = _bounds(child as Node3D, frame * (child as Node3D).transform, found)
	return found

class Icon extends Control:
	var id := ""

	func _init(item_id := "", side := 56.0) -> void:
		id = item_id
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_item(item_id: String) -> void:
		id = item_id
		queue_redraw()

	func _draw() -> void:
		if id != "":
			var script: GDScript = load("res://scripts/items.gd")
			draw_texture_rect(script.picture(id), Rect2(Vector2.ZERO, size), false)
