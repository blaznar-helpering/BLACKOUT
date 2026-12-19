extends Control

var touch_id := -1
var stick := Vector2.ZERO
const RADIUS := 62.0

func _ready() -> void:
	add_to_group("touch_joystick")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = OS.get_name().to_lower() == "android" or OS.get_name().to_lower() == "ios" or DisplayServer.get_name().to_lower() == "android" or DisplayServer.get_name().to_lower() == "ios" or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var local_pos := get_global_transform_with_canvas().affine_inverse() * event.position
		if event.pressed and touch_id == -1 and Rect2(Vector2.ZERO, size).has_point(local_pos):
			touch_id = event.index
			_update_stick(local_pos)
		elif not event.pressed and event.index == touch_id:
			_reset()
	elif event is InputEventScreenDrag and event.index == touch_id:
		_update_stick(get_global_transform_with_canvas().affine_inverse() * event.position)

func _update_stick(local_pos: Vector2) -> void:
	stick = ((local_pos - size * 0.5) / RADIUS).limit_length(1.0)
	if stick.length() < 0.12:
		stick = Vector2.ZERO
	queue_redraw()

func _reset() -> void:
	touch_id = -1
	stick = Vector2.ZERO
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_reset()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 8.0, Color(0.04, 0.12, 0.15, 0.55))
	draw_arc(center, RADIUS, 0, TAU, 64, Color(0.35, 0.8, 0.85, 0.65), 2.0, true)
	draw_circle(center + stick * RADIUS, 23.0, Color(0.45, 0.85, 0.9, 0.75))
