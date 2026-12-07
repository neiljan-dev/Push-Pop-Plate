extends Node2D

signal interact

const UI = preload("res://game/ui/style.gd")

func _ready() -> void:
	add_pad(Vector2(82, 390), "▲", &"move_up")
	add_pad(Vector2(31, 441), "◀", &"move_left")
	add_pad(Vector2(133, 441), "▶", &"move_right")
	add_pad(Vector2(82, 492), "▼", &"move_down")
	var use := add_pad(Vector2(918, 473), "USE", &"", 100.0)
	use.pressed.connect(func(): interact.emit())

func add_pad(center: Vector2, caption: String, action: StringName, width := 56.0) -> TouchScreenButton:
	var pad := TouchScreenButton.new()
	var area := RectangleShape2D.new()
	area.size = Vector2(width, 56)
	pad.shape = area
	pad.position = center
	pad.action = action
	pad.passby_press = not action.is_empty()
	add_child(pad)
	var panel := Panel.new()
	panel.position = -area.size / 2
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var normal := UI.box(Color("#283735ce"), UI.TEAL)
	var pressed := UI.box(UI.TEAL, UI.AMBER)
	panel.add_theme_stylebox_override("panel", normal)
	pad.add_child(panel)
	var label := UI.label(panel, caption, Rect2(Vector2.ZERO, area.size), 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pad.pressed.connect(func(): panel.add_theme_stylebox_override("panel", pressed))
	pad.released.connect(func(): panel.add_theme_stylebox_override("panel", normal))
	return pad
