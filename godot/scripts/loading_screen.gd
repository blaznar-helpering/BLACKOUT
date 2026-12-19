extends CanvasLayer

var busy := false

func start_game() -> void:
	if busy:
		return
	busy = true
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := ColorRect.new()
	background.color = Color(0.012, 0.018, 0.025, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(center)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	center.add_child(stack)
	var heading := Label.new()
	heading.text = "BLACKOUT"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	stack.add_child(heading)
	var status := Label.new()
	status.text = "Loading world..."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 22)
	stack.add_child(status)
	# Draw the overlay before the synchronous scene construction begins.
	await RenderingServer.frame_post_draw
	var tree := get_tree()
	var error := tree.change_scene_to_file("res://scenes/game.tscn")
	if error != OK:
		status.text = "Unable to load world."
		var back := Button.new()
		back.text = "Back to menu"
		stack.add_child(back)
		back.pressed.connect(_return_to_menu)
		return
	await tree.scene_changed
	await RenderingServer.frame_post_draw
	queue_free()

func _return_to_menu() -> void:
	queue_free()
