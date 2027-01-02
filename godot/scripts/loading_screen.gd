extends CanvasLayer

const WORLD_PATH := "res://scenes/game.tscn"
const TIMEOUT_SECONDS := 60.0
var busy := false
var elapsed := 0.0
var status: Label
var progress_bar: ProgressBar
var retry_button: Button
var back_button: Button
var requested := false
var switching := false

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
	stack.custom_minimum_size = Vector2(300, 0)
	stack.add_theme_constant_override("separation", 14)
	center.add_child(stack)
	var heading := Label.new()
	heading.text = "BLACKOUT"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	stack.add_child(heading)
	status = Label.new()
	status.text = "Loading world..."
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(status)
	progress_bar = ProgressBar.new()
	progress_bar.max_value = 100
	progress_bar.show_percentage = true
	stack.add_child(progress_bar)
	retry_button = Button.new()
	retry_button.text = "Retry"
	retry_button.visible = false
	retry_button.pressed.connect(_retry)
	stack.add_child(retry_button)
	back_button = Button.new()
	back_button.text = "Back to menu"
	back_button.visible = false
	back_button.pressed.connect(_return_to_menu)
	stack.add_child(back_button)
	# Defer the request until the next process tick; never wait for a GPU draw signal.
	set_process(true)

func _process(delta: float) -> void:
	if not busy or switching:
		return
	elapsed += delta
	if not requested:
		var err := ResourceLoader.load_threaded_request(WORLD_PATH, "PackedScene")
		if err != OK:
			_fail("Could not start loading world.")
			return
		requested = true
	var progress: Array = []
	var state := ResourceLoader.load_threaded_get_status(WORLD_PATH, progress)
	if not progress.is_empty():
		progress_bar.value = float(progress[0]) * 100.0
	status.text = "Loading world... %ds" % int(elapsed)
	if state == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(WORLD_PATH) as PackedScene
		if packed == null:
			_fail("World resource is invalid.")
			return
		switching = true
		status.text = "Starting world..."
		var err := get_tree().change_scene_to_packed(packed)
		if err != OK:
			switching = false
			_fail("Could not start world.")
			return
		# The loader is attached to the root, not the outgoing menu.
		await get_tree().process_frame
		await get_tree().process_frame
		queue_free()
	elif state == ResourceLoader.THREAD_LOAD_FAILED or state == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_fail("World loading failed.")
	elif elapsed >= TIMEOUT_SECONDS:
		_fail("Loading timed out. Retry or return to menu.")

func _fail(message: String) -> void:
	busy = false
	status.text = message
	retry_button.visible = true
	back_button.visible = true

func _retry() -> void:
	# Reuse an outstanding request if it is still running.
	var state := ResourceLoader.load_threaded_get_status(WORLD_PATH)
	requested = state == ResourceLoader.THREAD_LOAD_IN_PROGRESS or state == ResourceLoader.THREAD_LOAD_LOADED
	elapsed = 0.0
	switching = false
	busy = true
	retry_button.visible = false
	back_button.visible = false
	progress_bar.value = 0

func _return_to_menu() -> void:
	busy = false
	queue_free()
