extends CanvasLayer
# Backpack screen (tools, gear, food, materials, crafting) and the five-slot hotbar.

const ITEMS := preload("res://scripts/items.gd")
const TABS := [["ALL", ""], ["TOOLS", "tool"], ["ARMOR", "gear"], ["FOOD", "food"], ["MATERIALS", "material"], ["CRAFT", "craft"]]

var game: Node3D
var window: Control
var grid: GridContainer
var detail: VBoxContainer
var armor_row: HBoxContainer
var armor_label: Label
var hotbar: HBoxContainer
var crosshair: Label
var slots: Array = ["", "", "", "", ""]
var selected := 0
var tab := 0
var focus := ""

func setup(owner_game: Node3D) -> void:
	game = owner_game
	layer = 8
	var saved: Array = flags().get("hotbar", [])
	if saved.size() == 5:
		slots = saved.duplicate()
	_build_hotbar()
	_build_window()
	# Something to aim with while a bow or the energy blade is in hand.
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 34)
	crosshair.add_theme_constant_override("outline_size", 6)
	crosshair.add_theme_color_override("font_outline_color", Color.BLACK)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(crosshair)
	move_child(crosshair, 0)
	select(0)

func flags() -> Dictionary:
	return SaveManager.current_save.get("world_flags", {})

func count(id: String) -> int:
	return int(SaveManager.current_save.get("inventory", {}).get(id, 0))

func add(id: String, amount: int) -> void:
	SaveManager.set_inventory_item(id, count(id) + amount)
	# New tools go straight into a free hotbar slot.
	if amount > 0 and ITEMS.category(id) == "tool" and not slots.has(id) and slots.has(""):
		assign(id, slots.find(""))
	refresh()

func worn() -> Array:
	return flags().get("worn", [])

func armor() -> float:
	var total := 0.0
	for id in worn():
		total += float(ITEMS.ARMOR.get(id, 0.0))
	return minf(total, 0.8)

func worn_in(part: String) -> String:
	for id in worn():
		if ITEMS.slot(id) == part:
			return id
	return ""

# All four pieces of one ore.
func full_set(prefix: String) -> bool:
	var pieces := 0
	for id in worn():
		if str(id).begins_with(prefix + "_"):
			pieces += 1
	return pieces == 4

func held() -> String:
	var id: String = slots[selected]
	return id if id != "" and count(id) > 0 else ""

func assign(id: String, index: int) -> void:
	for i in range(5):
		if slots[i] == id:
			slots[i] = ""
	slots[index] = id
	SaveManager.set_world_flag("hotbar", slots.duplicate())
	select(selected)

# ---------- hotbar ----------

func _slot_button(side: float) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(side, side)
	button.add_to_group("touch_ui")
	var icon := ITEMS.Icon.new("", side - 16.0)
	icon.name = "Icon"
	icon.position = Vector2(8, 8)
	icon.size = Vector2(side - 16.0, side - 16.0)
	button.add_child(icon)
	var number := Label.new()
	number.name = "Count"
	number.add_theme_font_size_override("font_size", 15)
	number.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	number.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	number.grow_vertical = Control.GROW_DIRECTION_BEGIN
	number.offset_left = -6
	number.offset_top = -4
	number.offset_right = -6
	number.offset_bottom = -2
	button.add_child(number)
	return button

func _fill(button: Button, id: String, show_count := true) -> void:
	var icon: Control = button.get_node("Icon")
	icon.call("set_item", id)
	icon.modulate.a = 1.0 if id == "" or count(id) > 0 else 0.3
	var number: Label = button.get_node("Count")
	number.text = str(count(id)) if show_count and count(id) > 1 else ""

func _build_hotbar() -> void:
	hotbar = HBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 6)
	add_child(hotbar)
	hotbar.anchor_left = 0.5
	hotbar.anchor_right = 0.5
	hotbar.anchor_top = 1.0
	hotbar.anchor_bottom = 1.0
	hotbar.offset_left = -187
	hotbar.offset_right = 187
	hotbar.offset_top = -84
	hotbar.offset_bottom = -14
	for i in range(5):
		var button := _slot_button(70.0)
		button.toggle_mode = true
		button.pressed.connect(select.bind(i))
		hotbar.add_child(button)

func select(index: int) -> void:
	selected = clampi(index, 0, 4)
	for i in range(5):
		var button: Button = hotbar.get_child(i)
		button.set_pressed_no_signal(i == selected)
		_fill(button, slots[i])
	if crosshair != null:
		crosshair.visible = held() != ""
	game.update_ability_button()
	if is_instance_valid(game.body_model):
		game.body_model.hold(held())

# ---------- backpack window ----------

func _build_window() -> void:
	window = Control.new()
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(window)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.65)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(shade)
	var panel := PanelContainer.new()
	panel.add_to_group("touch_ui")
	window.add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -500
	panel.offset_right = 500
	panel.offset_top = -300
	panel.offset_bottom = 300
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	for i in range(TABS.size()):
		var button := Button.new()
		button.text = TABS[i][0]
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(132, 48)
		button.pressed.connect(func() -> void:
			tab = i
			focus = ""
			refresh())
		top.add_child(button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var close := Button.new()
	close.text = "CLOSE"
	close.custom_minimum_size = Vector2(110, 48)
	close.pressed.connect(func() -> void: game._toggle_inventory())
	top.add_child(close)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	stack.add_child(columns)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var side := PanelContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(side)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	side.add_child(detail)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	stack.add_child(bottom)
	armor_label = Label.new()
	armor_label.custom_minimum_size = Vector2(150, 0)
	bottom.add_child(armor_label)
	armor_row = HBoxContainer.new()
	armor_row.add_theme_constant_override("separation", 8)
	bottom.add_child(armor_row)
	# One space for each part of the body.
	for part in ["head", "chest", "hands", "feet"]:
		var button := _slot_button(64.0)
		button.pressed.connect(func() -> void:
			var id := worn_in(part)
			if id != "":
				focus = id
				tab = 2
				refresh())
		armor_row.add_child(button)
	window.hide()

func is_open() -> bool:
	return window.visible

func set_open(open: bool) -> void:
	window.visible = open
	hotbar.visible = not open
	if open:
		refresh()

func _shown() -> Array:
	var kind: String = TABS[tab][1]
	if kind == "craft":
		return ITEMS.RECIPES.keys()
	var list: Array = []
	for id in ITEMS.DATA:
		if count(id) > 0 and (kind == "" or ITEMS.category(id) == kind):
			list.append(id)
	return list

func refresh() -> void:
	if hotbar == null:
		return
	for i in range(5):
		_fill(hotbar.get_child(i), slots[i])
	if window == null or not window.visible:
		return
	var tabs: Node = window.get_child(1).get_child(0).get_child(0)
	for i in range(TABS.size()):
		(tabs.get_child(i) as Button).set_pressed_no_signal(i == tab)
	var list := _shown()
	if focus == "" and not list.is_empty():
		focus = list[0]
	for child in grid.get_children():
		child.queue_free()
	var crafting: bool = TABS[tab][1] == "craft"
	for i in range(maxi(24, list.size())):
		var button := _slot_button(94.0)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		var id: String = list[i] if i < list.size() else ""
		_fill(button, id, not crafting)
		if crafting and id != "":
			button.get_node("Icon").modulate.a = 1.0 if _affordable(id) else 0.35
		button.toggle_mode = true
		button.set_pressed_no_signal(id != "" and id == focus)
		if id != "":
			button.pressed.connect(func() -> void:
				focus = id
				refresh())
		grid.add_child(button)
	var parts := ["head", "chest", "hands", "feet"]
	for i in range(parts.size()):
		var button: Button = armor_row.get_child(i)
		_fill(button, worn_in(parts[i]), false)
		button.text = parts[i].to_upper() if worn_in(parts[i]) == "" else ""
		button.add_theme_font_size_override("font_size", 13)
	var bonus := ""
	if full_set("cyan"):
		bonus = "   SWIFT SET"
	elif full_set("red"):
		bonus = "   UNDYING SET"
	armor_label.text = "ARMOR  %d%%%s\nHEALTH  %d%%" % [roundi(armor() * 100.0), bonus, int(game.health)]
	_show_detail(crafting)

func _label(text: String, size := 18, color := Color(0.82, 0.86, 0.86)) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	detail.add_child(label)

func _action(text: String, action: Callable, enabled := true) -> void:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(0, 46)
	button.pressed.connect(action)
	detail.add_child(button)

func _show_detail(crafting: bool) -> void:
	for child in detail.get_children():
		child.queue_free()
	if focus == "":
		_label("Your backpack is empty here.")
		return
	var id := focus
	var picture := ITEMS.Icon.new(id, 110.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail.add_child(picture)
	_label(ITEMS.title(id), 26, Color(0.96, 0.84, 0.55))
	_label(str(ITEMS.DATA[id][2]) if ITEMS.DATA.has(id) else "")
	if crafting or (count(id) == 0 and ITEMS.RECIPES.has(id)):
		for part in ITEMS.RECIPES[id]:
			var need: int = ITEMS.RECIPES[id][part]
			_label("%s  %d / %d" % [ITEMS.title(part), count(part), need], 18, Color(0.55, 0.85, 0.6) if count(part) >= need else Color(0.9, 0.45, 0.4))
		var unique: bool = ITEMS.category(id) in ["tool", "gear"] and count(id) > 0
		_action("ALREADY OWNED" if unique else "CRAFT", _craft.bind(id), _affordable(id) and not unique)
		return
	_label("You have %d" % count(id), 15)
	match ITEMS.category(id):
		"tool":
			_action("HOLD IN SLOT %d" % (selected + 1), func() -> void:
				assign(id, selected)
				refresh())
		"gear":
			_action("TAKE OFF" if worn().has(id) else "WEAR", _wear.bind(id), count(id) > 0)
		"food":
			_action("USE", func() -> void: game.consume(id), count(id) > 0)

func _affordable(id: String) -> bool:
	for part in ITEMS.RECIPES[id]:
		if count(part) < int(ITEMS.RECIPES[id][part]):
			return false
	return true

func _craft(id: String) -> void:
	if not _affordable(id):
		return
	for part in ITEMS.RECIPES[id]:
		SaveManager.set_inventory_item(part, count(part) - int(ITEMS.RECIPES[id][part]))
	# An upgraded bow takes the old one's place on the hotbar.
	for part in ITEMS.RECIPES[id]:
		if ITEMS.category(part) == "tool" and slots.has(part):
			slots[slots.find(part)] = id
			SaveManager.set_world_flag("hotbar", slots.duplicate())
	add(id, int(ITEMS.OUTPUT.get(id, 1)))
	select(selected)
	game.body_model.play("craft")
	game._set_status_message("CRAFTED %s" % ITEMS.title(id).to_upper())
	if ITEMS.ARMOR.has(id):
		_wear(id)

func _wear(id: String) -> void:
	var list: Array = worn().duplicate()
	if list.has(id):
		list.erase(id)
	else:
		for other in list.duplicate():
			if ITEMS.slot(other) == ITEMS.slot(id):
				list.erase(other)
		list.append(id)
	SaveManager.set_world_flag("worn", list)
	game.body_model.dress(list)
	game.apply_set_bonus()
	refresh()
