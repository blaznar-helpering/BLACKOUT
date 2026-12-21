extends Control

const GAME_SCENE := "res://scenes/game.tscn"
var content: VBoxContainer
var status_label: Label

func _ready() -> void:
	_build_main_menu()

func _clear_screen() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _make_screen(title_text: String) -> VBoxContainer:
	_clear_screen()
	var screen_size := get_viewport_rect().size
	var compact_layout := screen_size.x < 700.0
	var menu_width := minf(360.0, screen_size.x * (0.48 if compact_layout else 0.30))
	# Keep the startup menu independent of 3D rendering on Android.
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.035, 0.045, 1.0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.008, 0.012, 0.28)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var title := Label.new()
	title.text = title_text
	title.position = Vector2(maxf(menu_width + 20.0, screen_size.x - 610.0), 36)
	title.size = Vector2(maxf(180.0, screen_size.x - title.position.x - 24.0), 76)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_font_size_override("font_size", 48 if compact_layout else 64)
	title.add_theme_color_override("font_color", Color(0.88, 0.94, 0.94))
	title.add_theme_color_override("font_shadow_color", Color(0.65, 0.015, 0.01))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "SURVIVE  •  EXPLORE  •  ESCAPE"
	subtitle.position = Vector2(maxf(menu_width + 12.0, screen_size.x - 530.0), 112)
	subtitle.size = Vector2(maxf(170.0, screen_size.x - subtitle.position.x - 24.0), 30)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.8, 0.18, 0.13))
	add_child(subtitle)

	var panel := PanelContainer.new()
	panel.position = Vector2(14, 150 if not compact_layout else 128)
	panel.size = Vector2(menu_width, minf(470.0, screen_size.y - 150.0))
	panel.custom_minimum_size = Vector2(menu_width, minf(470.0, screen_size.y - 150.0))
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.008, 0.014, 0.02, 0.82)
	panel_style.border_color = Color(0.55, 0.035, 0.025, 0.85)
	panel_style.border_width_right = 2
	panel_style.content_margin_left = 12 if compact_layout else 22
	panel_style.content_margin_right = 12 if compact_layout else 22
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 13)
	panel.add_child(stack)
	content = stack
	return stack

func _add_button(label_text: String, callback: Callable, disabled := false) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = disabled
	button.add_theme_font_size_override("font_size", 17)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.055, 0.09, 0.11, 1)
	normal.border_color = Color(0.12, 0.48, 0.52, 0.8)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.08, 0.19, 0.21, 1)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(callback)
	content.add_child(button)
	return button

func _build_main_menu() -> void:
	_make_screen("BLACKOUT")
	var chapter_text := "NO ACTIVE SAVE"
	if SaveManager.has_save():
		var data := SaveManager.load_game()
		chapter_text = "SAVE FOUND  //  " + str(data.get("chapter_name", "The Incident"))
	var info := Label.new()
	info.text = chapter_text
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color(0.58, 0.7, 0.72))
	content.add_child(info)
	_add_button("CONTINUE", _continue_game, not SaveManager.has_save())
	_add_button("NEW GAME", _start_new_game)
	_add_button("SETTINGS", _build_settings)
	_add_button("CREDITS", _build_credits)
	status_label = Label.new()
	status_label.text = "EARLY GODOT 4 DEVELOPMENT BUILD"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 10)
	status_label.add_theme_color_override("font_color", Color(0.35, 0.47, 0.5))
	content.add_child(status_label)

func _start_new_game() -> void:
	if SaveManager.has_save():
		var confirmation := ConfirmationDialog.new()
		confirmation.dialog_text = "Start a new campaign and replace the existing local save?"
		confirmation.confirmed.connect(func() -> void:
			SaveManager.new_game()
			SaveManager.set_world_flag("play_intro", true)
			_enter_game_with_loading()
		)
		add_child(confirmation)
		confirmation.popup_centered()
		return
	SaveManager.new_game()
	SaveManager.set_world_flag("play_intro", true)
	_enter_game_with_loading()

func _continue_game() -> void:
	if not SaveManager.has_save():
		return
	SaveManager.load_game()
	_enter_game_with_loading()

func _build_settings() -> void:
	_make_screen("SETTINGS")
	var preset_label := Label.new()
	preset_label.text = "GRAPHICS PRESET"
	content.add_child(preset_label)
	var preset := OptionButton.new()
	for option in ["Battery Saver", "Balanced", "High", "Ultra"]:
		preset.add_item(option)
	var current_preset := SaveManager.get_graphics_preset()
	var selected := 0
	for index in range(preset.item_count):
		if preset.get_item_text(index) == current_preset:
			selected = index
	preset.select(selected)
	preset.item_selected.connect(func(index: int) -> void:
		var chosen := preset.get_item_text(index)
		SaveManager.set_setting("graphics_preset", chosen)
		var distance := 35.0 if chosen == "Battery Saver" else (150.0 if chosen == "Ultra" else (90.0 if chosen == "High" else 55.0))
		SaveManager.set_setting("render_distance", distance)
		SaveManager.apply_frame_limit()
	)
	content.add_child(preset)

	var sensitivity_label := Label.new()
	sensitivity_label.text = "LOOK SENSITIVITY"
	content.add_child(sensitivity_label)
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.5
	sensitivity.max_value = 3.0
	sensitivity.step = 0.1
	sensitivity.value = float(SaveManager.get_setting("look_sensitivity", 1.0))
	sensitivity.value_changed.connect(func(value: float) -> void:
		SaveManager.set_setting("look_sensitivity", value)
	)
	content.add_child(sensitivity)

	var brightness_label := Label.new()
	brightness_label.text = "BRIGHTNESS"
	content.add_child(brightness_label)
	var brightness := HSlider.new()
	brightness.min_value = 0.7
	brightness.max_value = 1.4
	brightness.step = 0.05
	brightness.value = float(SaveManager.get_setting("brightness", 1.0))
	brightness.value_changed.connect(func(value: float) -> void:
		SaveManager.set_setting("brightness", value)
	)
	content.add_child(brightness)

	var fov_label := Label.new()
	fov_label.text = "FIELD OF VIEW"
	content.add_child(fov_label)
	var fov := HSlider.new()
	fov.min_value = 65.0
	fov.max_value = 100.0
	fov.step = 1.0
	fov.value = float(SaveManager.get_setting("fov", 78.0))
	fov.value_changed.connect(func(value: float) -> void:
		SaveManager.set_setting("fov", value)
	)
	content.add_child(fov)

	var invert := CheckButton.new()
	invert.text = "INVERT VERTICAL LOOK"
	invert.button_pressed = bool(SaveManager.get_setting("invert_look", false))
	invert.toggled.connect(func(value: bool) -> void:
		SaveManager.set_setting("invert_look", value)
	)
	content.add_child(invert)

	_add_button("RESTORE DEFAULTS", func() -> void:
		SaveManager.set_setting("graphics_preset", "Balanced")
		SaveManager.set_setting("look_sensitivity", 1.0)
		SaveManager.set_setting("brightness", 1.0)
		SaveManager.set_setting("fov", 78.0)
		SaveManager.set_setting("render_distance", 55.0)
		SaveManager.set_setting("invert_look", false)
		_build_settings()
	)
	_add_button("BACK", _build_main_menu)
	SaveManager.apply_frame_limit()

func _build_credits() -> void:
	_make_screen("CREDITS")
	var credits := Label.new()
	credits.text = "BLACKOUT\nAn original sci-fi game project\n\nStory and direction: BLACKOUT team\nEngine: Godot 4\n\nEarly development build"
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.add_theme_font_size_override("font_size", 16)
	content.add_child(credits)
	_add_button("BACK", _build_main_menu)

func _enter_game_with_loading() -> void:
	var err := get_tree().change_scene_to_file(GAME_SCENE)
	if err != OK:
		status_label.text = "Could not start world. Please try again."
