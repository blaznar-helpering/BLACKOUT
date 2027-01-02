extends RefCounted
# One dark, thin-bordered style for every button and panel.

static func theme() -> Theme:
	var result := Theme.new()
	var normal := _box(Color(0.015, 0.022, 0.028, 0.62), Color(0.55, 0.66, 0.68, 0.35))
	var pressed := _box(Color(0.22, 0.03, 0.025, 0.85), Color(0.85, 0.2, 0.14, 0.9))
	result.set_stylebox("normal", "Button", normal)
	result.set_stylebox("hover", "Button", normal)
	result.set_stylebox("pressed", "Button", pressed)
	result.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	result.set_stylebox("panel", "PanelContainer", _box(Color(0.008, 0.012, 0.016, 0.8), Color(0.5, 0.06, 0.04, 0.7)))
	result.set_color("font_color", "Button", Color(0.82, 0.87, 0.87))
	result.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.6), Color(1, 1, 1, 0.15)))
	result.set_stylebox("fill", "ProgressBar", _box(Color(0.55, 0.08, 0.06, 0.95), Color(0, 0, 0, 0)))
	return result

static func _box(color: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.set_content_margin_all(8)
	return box

static func overlay(parent: Node, shader: Shader, layer_index: int) -> void:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	parent.add_child(layer)
	var rect := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
