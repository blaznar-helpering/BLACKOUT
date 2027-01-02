extends Control

var touch_id := -1
var stick := Vector2.ZERO
const RADIUS := 62.0

func _ready() -> void:
	add_to_group("touch_joystick")
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed and event.index == touch_id:
		# Release must clear the captured finger even if the game was paused meanwhile.
		_reset()
		return
	if not is_visible_in_tree() or get_tree().paused:
		if get_tree().paused:
			_reset()
		return
	if event is InputEventScreenTouch:
		var local_event := make_input_local(event) as InputEventScreenTouch
		var local_pos := local_event.position
		if event.pressed and touch_id == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
			touch_id = event.index
			_update_stick(local_pos)
	elif event is InputEventScreenDrag and event.index == touch_id:
		var local_event := make_input_local(event) as InputEventScreenDrag
		_update_stick(local_event.position)

func _update_stick(local_pos: Vector2) -> void:
	var new_stick := ((local_pos - size * 0.5) / RADIUS).limit_length(1.0)
	if new_stick.length() < 0.12:
		new_stick = Vector2.ZERO
	if new_stick.distance_to(stick) > 0.005:
		stick = new_stick
		queue_redraw()

func _reset() -> void:
	touch_id = -1
	if stick != Vector2.ZERO:
		stick = Vector2.ZERO
		queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_reset()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 8.0, Color(0.025, 0.07, 0.09, 0.78))
	draw_arc(center, RADIUS + 7.0, 0, TAU, 64, Color(0.2, 0.48, 0.52, 0.7), 2.0, true)
	draw_arc(center, RADIUS, 0, TAU, 64, Color(0.35, 0.8, 0.85, 0.65), 2.0, true)
	draw_circle(center + stick * RADIUS, 23.0, Color(0.45, 0.85, 0.9, 0.92))
	draw_string(ThemeDB.fallback_font, center + Vector2(-19, RADIUS + 25), "MOVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.72, 0.9, 0.92, 0.9))
