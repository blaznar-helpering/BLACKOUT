extends RefCounted
# Easy, Normal and Hardcore. Normal is the game as first tuned.

const MODES := {
	# damage taken, hunger and thirst drain, boss pace, gathering, arrows per crimson arm, knuckle cost
	"easy": {"damage": 0.45, "drain": 0.4, "pace": 0.75, "gather": 2, "red": 2, "punch": 0.0},
	"normal": {"damage": 1.0, "drain": 1.0, "pace": 1.0, "gather": 1, "red": 3, "punch": 0.2},
	"hardcore": {"damage": 1.75, "drain": 1.6, "pace": 1.3, "gather": 1, "red": 5, "punch": 0.2},
}

static func mode() -> String:
	var id := str(SaveManager.current_save.get("world_flags", {}).get("difficulty", "normal"))
	return id if MODES.has(id) else "normal"

static func value(key: String) -> float:
	return float(MODES[mode()][key])
