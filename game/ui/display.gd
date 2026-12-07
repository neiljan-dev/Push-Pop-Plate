extends Node

# Gameplay and UI share the coordinates of the original half-size Photoshop layout.
const ART_SIZE := Vector2(990, 540)
const DESIGN_SIZE := Vector2(1920, 1080)
const ART_SCALE := DESIGN_SIZE.x / ART_SIZE.x
const EXTRA_HEIGHT := DESIGN_SIZE.y / ART_SCALE - ART_SIZE.y
const FRAME := Rect2(0, -EXTRA_HEIGHT, ART_SIZE.x, ART_SIZE.y + EXTRA_HEIGHT)

var previous_mode := Window.MODE_WINDOWED
var windowed_rect := Rect2i()

func _ready() -> void:
	var window := get_window()
	window.content_scale_factor = ART_SCALE
	window.global_canvas_transform = Transform2D(0, Vector2(0, EXTRA_HEIGHT))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11 and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		toggle_fullscreen()

func toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode = previous_mode
		if previous_mode == Window.MODE_WINDOWED and windowed_rect.has_area():
			window.size = windowed_rect.size
			window.position = windowed_rect.position
	else:
		previous_mode = window.mode
		if previous_mode == Window.MODE_WINDOWED:
			windowed_rect = Rect2i(window.position, window.size)
		window.mode = Window.MODE_FULLSCREEN
