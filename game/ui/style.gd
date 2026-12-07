class_name DinerUI
extends RefCounted

const INK := Color("#2c2625")
const DARK := Color("#283735")
const TEAL := Color("#416e65")
const CREAM := Color("#fff0ca")
const AMBER := Color("#ffc66a")
const PAPER := Color("#f5dfaf")
const MUTED := Color("#bad2bc")

static func box(fill: Color, edge: Color, border := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(4)
	return style

static func place(node: Control, parent: Control, bounds: Rect2) -> void:
	parent.add_child(node)
	node.position = bounds.position
	node.size = bounds.size

static func panel(parent: Control, bounds: Rect2, fill: Color, edge: Color) -> Panel:
	var node := Panel.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", box(fill, edge))
	place(node, parent, bounds)
	return node

static func label(parent: Control, value: String, bounds: Rect2, font_size := 16, color := CREAM) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place(node, parent, bounds)
	return node

static func button(parent: Control, value: String, bounds: Rect2, action: Callable) -> Button:
	var node := Button.new()
	node.text = value
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fill: Color = {"normal": TEAL, "hover": Color("#598679"), "pressed": INK, "disabled": Color("#46433b"), "focus": Color.TRANSPARENT}[state]
		node.add_theme_stylebox_override(state, box(fill, AMBER if state in ["hover","focus"] else DARK))
	node.add_theme_color_override("font_color", CREAM)
	node.pressed.connect(action)
	place(node, parent, bounds)
	return node

static func texture(parent: Control, tex: Texture2D, bounds: Rect2) -> TextureRect:
	var node := TextureRect.new()
	node.texture = tex
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node, parent, bounds)
	return node

static var _icons: Dictionary = {}

static func food(key: String) -> Texture2D:
	if not _icons.has(key):
		_icons[key] = load("res://assets/food/%s.png" % key)
	return _icons[key]

static func dish_icon(dish: String) -> Texture2D:
	return food({"Burger":"burger", "Fried Chicken":"golden", "Pizza":"pizza"}[dish])

static func appear(control: Control) -> void:
	control.modulate.a = 0
	control.create_tween().tween_property(control, "modulate:a", 1.0, 0.16)
