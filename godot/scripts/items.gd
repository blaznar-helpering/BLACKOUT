extends RefCounted
# Every item in the game, its recipe, and a small drawn icon for each.

const DATA := {
	"hatchet": ["Hatchet", "tool", "Fells a dead tree in one swing."],
	"pickaxe": ["Pickaxe", "tool", "Breaks ore rocks into stone and scrap."],
	"knife": ["Knife", "tool", "More food from bushes. Skins hide from traps."],
	"spear": ["Spear", "tool", "Spear fish straight out of the water."],
	"hammer": ["Hammer", "tool", "Building costs 1 less timber."],
	"fishing_rod": ["Fishing rod", "tool", "Fish at a pond or the lake."],
	"helmet": ["Scrap helmet", "gear", "Blocks 12% of damage."],
	"vest": ["Plated vest", "gear", "Blocks 22% of damage."],
	"gauntlets": ["Gauntlets", "gear", "Blocks 8% of damage."],
	"boots": ["Padded boots", "gear", "Blocks 8% of damage. Softer landings."],
	"bandage": ["Bandage", "food", "Restores 35 health."],
	"boiled_water": ["Boiled water", "food", "Safe to drink. +30 water."],
	"cooked_fish": ["Cooked fish", "food", "+40 food."],
	"cooked_meat": ["Cooked meat", "food", "+35 food."],
	"raw_fish": ["Raw fish", "food", "+10 food. May make you sick."],
	"raw_meat": ["Raw meat", "food", "+10 food. May make you sick."],
	"timber": ["Timber", "material", "From dead trees."],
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
	"hatchet": {"timber": 2, "stone": 1},
	"pickaxe": {"timber": 3, "stone": 2},
	"knife": {"stone": 1, "scrap": 1},
	"spear": {"timber": 3, "stone": 1},
	"hammer": {"timber": 2, "scrap": 2},
	"fishing_rod": {"timber": 3},
	"bandage": {"cloth": 2},
	"helmet": {"scrap": 4, "cloth": 1},
	"vest": {"hide": 3, "scrap": 3},
	"gauntlets": {"hide": 2, "scrap": 1},
	"boots": {"hide": 2, "cloth": 1},
}
const ARMOR := {"helmet": 0.12, "vest": 0.22, "gauntlets": 0.08, "boots": 0.08}

static func title(id: String) -> String:
	return str(DATA[id][0]) if DATA.has(id) else id.capitalize()

static func category(id: String) -> String:
	return str(DATA[id][1]) if DATA.has(id) else "material"

class Icon extends Control:
	var id := ""

	func _init(item_id := "", side := 56.0) -> void:
		id = item_id
		custom_minimum_size = Vector2(side, side)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_item(item_id: String) -> void:
		id = item_id
		queue_redraw()

	func _poly(points: Array, color: Color) -> void:
		var scaled := PackedVector2Array()
		for p in points:
			scaled.append(p * size / 100.0)
		draw_colored_polygon(scaled, color)

	func _line(a: Vector2, b: Vector2, color: Color, width: float) -> void:
		draw_line(a * size / 100.0, b * size / 100.0, color, width * size.x / 100.0, true)

	func _dot(center: Vector2, radius: float, color: Color) -> void:
		draw_circle(center * size / 100.0, radius * size.x / 100.0, color)

	func _draw() -> void:
		var wood := Color(0.55, 0.37, 0.2)
		var steel := Color(0.68, 0.73, 0.76)
		var dark := Color(0.34, 0.38, 0.42)
		var leather := Color(0.5, 0.33, 0.22)
		match id:
			"hatchet":
				_line(Vector2(25, 85), Vector2(68, 22), wood, 9)
				_poly([Vector2(55, 15), Vector2(86, 12), Vector2(90, 45), Vector2(68, 35)], steel)
			"pickaxe":
				_line(Vector2(28, 88), Vector2(62, 25), wood, 9)
				_poly([Vector2(10, 32), Vector2(50, 12), Vector2(92, 40), Vector2(55, 27)], steel)
			"knife":
				_line(Vector2(18, 82), Vector2(40, 60), leather, 13)
				_poly([Vector2(36, 56), Vector2(85, 12), Vector2(80, 38), Vector2(46, 66)], steel)
			"spear":
				_line(Vector2(12, 90), Vector2(72, 30), wood, 6)
				_poly([Vector2(66, 22), Vector2(94, 6), Vector2(80, 36)], steel)
			"hammer":
				_line(Vector2(28, 86), Vector2(62, 34), wood, 10)
				_poly([Vector2(40, 18), Vector2(56, 6), Vector2(90, 44), Vector2(74, 56)], dark)
			"fishing_rod":
				_line(Vector2(15, 88), Vector2(75, 10), wood, 5)
				_line(Vector2(75, 10), Vector2(82, 68), steel, 2)
				_dot(Vector2(82, 72), 6, Color(0.75, 0.2, 0.15))
			"helmet":
				_poly([Vector2(18, 62), Vector2(22, 34), Vector2(40, 16), Vector2(60, 16), Vector2(78, 34), Vector2(82, 62), Vector2(68, 62), Vector2(68, 48), Vector2(32, 48), Vector2(32, 62)], steel)
				_line(Vector2(50, 16), Vector2(50, 48), dark, 5)
			"vest":
				_poly([Vector2(26, 14), Vector2(40, 14), Vector2(50, 30), Vector2(60, 14), Vector2(74, 14), Vector2(88, 38), Vector2(74, 44), Vector2(74, 88), Vector2(26, 88), Vector2(26, 44), Vector2(12, 38)], leather)
				_poly([Vector2(32, 48), Vector2(68, 48), Vector2(68, 74), Vector2(32, 74)], dark)
			"gauntlets":
				_poly([Vector2(30, 88), Vector2(24, 44), Vector2(34, 16), Vector2(44, 18), Vector2(46, 40), Vector2(52, 12), Vector2(62, 13), Vector2(62, 40), Vector2(70, 18), Vector2(79, 22), Vector2(72, 88)], leather)
				_line(Vector2(28, 68), Vector2(73, 68), steel, 10)
			"boots":
				_poly([Vector2(28, 12), Vector2(54, 12), Vector2(56, 55), Vector2(86, 68), Vector2(86, 84), Vector2(28, 84)], leather)
				_line(Vector2(28, 86), Vector2(87, 86), dark, 8)
			"bandage":
				_poly([Vector2(14, 34), Vector2(86, 34), Vector2(86, 66), Vector2(14, 66)], Color(0.86, 0.84, 0.76))
				_line(Vector2(50, 40), Vector2(50, 60), Color(0.7, 0.1, 0.08), 7)
				_line(Vector2(40, 50), Vector2(60, 50), Color(0.7, 0.1, 0.08), 7)
			"boiled_water":
				_poly([Vector2(38, 10), Vector2(62, 10), Vector2(62, 24), Vector2(72, 36), Vector2(72, 90), Vector2(28, 90), Vector2(28, 36), Vector2(38, 24)], Color(0.55, 0.75, 0.8, 0.5))
				_poly([Vector2(31, 52), Vector2(69, 52), Vector2(69, 87), Vector2(31, 87)], Color(0.15, 0.5, 0.75))
			"raw_fish", "cooked_fish":
				var fish := Color(0.45, 0.6, 0.68) if id == "raw_fish" else Color(0.72, 0.45, 0.18)
				_poly([Vector2(10, 50), Vector2(34, 30), Vector2(62, 34), Vector2(74, 50), Vector2(62, 66), Vector2(34, 70)], fish)
				_poly([Vector2(70, 50), Vector2(92, 32), Vector2(92, 68)], fish)
				_dot(Vector2(26, 46), 4, Color.BLACK)
			"raw_meat", "cooked_meat":
				var meat := Color(0.68, 0.2, 0.22) if id == "raw_meat" else Color(0.5, 0.27, 0.12)
				_line(Vector2(55, 55), Vector2(86, 84), Color(0.9, 0.88, 0.8), 9)
				_dot(Vector2(43, 42), 29, meat)
				_dot(Vector2(36, 35), 9, meat.lightened(0.25))
			"timber":
				for i in range(3):
					var y := 30.0 + i * 21.0
					_line(Vector2(16, y), Vector2(80, y), wood.darkened(i * 0.12), 17)
					_dot(Vector2(80, y), 8.5, Color(0.8, 0.65, 0.42))
			"stone":
				_poly([Vector2(12, 74), Vector2(24, 42), Vector2(48, 30), Vector2(62, 52), Vector2(54, 80)], dark)
				_poly([Vector2(48, 78), Vector2(58, 52), Vector2(78, 48), Vector2(90, 66), Vector2(80, 82)], steel.darkened(0.2))
			"scrap":
				_poly([Vector2(12, 60), Vector2(46, 18), Vector2(58, 44), Vector2(36, 72)], steel)
				_poly([Vector2(46, 66), Vector2(86, 34), Vector2(88, 72), Vector2(62, 86)], dark)
				_dot(Vector2(34, 82), 8, steel)
			"cloth":
				_poly([Vector2(16, 26), Vector2(76, 16), Vector2(86, 72), Vector2(24, 84)], Color(0.5, 0.52, 0.58))
				_line(Vector2(22, 46), Vector2(80, 38), Color(0.66, 0.68, 0.74), 4)
				_line(Vector2(24, 64), Vector2(84, 55), Color(0.66, 0.68, 0.74), 4)
			"hide":
				_poly([Vector2(16, 18), Vector2(36, 30), Vector2(64, 30), Vector2(84, 18), Vector2(74, 50), Vector2(86, 84), Vector2(62, 70), Vector2(38, 70), Vector2(14, 84), Vector2(26, 50)], leather)
			"security_keycard":
				_poly([Vector2(14, 26), Vector2(86, 26), Vector2(86, 74), Vector2(14, 74)], Color(0.1, 0.5, 0.55))
				_poly([Vector2(22, 36), Vector2(40, 36), Vector2(40, 54), Vector2(22, 54)], Color(0.85, 0.75, 0.4))
				_line(Vector2(22, 65), Vector2(76, 65), Color.WHITE, 4)
			"core_a", "core_b", "core_c":
				_poly([Vector2(34, 14), Vector2(66, 14), Vector2(66, 86), Vector2(34, 86)], dark)
				_poly([Vector2(34, 40), Vector2(66, 40), Vector2(66, 60), Vector2(34, 60)], Color(0.2, 0.85, 0.9))
