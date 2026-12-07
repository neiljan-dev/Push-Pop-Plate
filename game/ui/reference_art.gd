@tool
extends NinePatchRect

const Layout = preload("res://game/ui/display.gd")

# Extend only the quiet strip above the door and lettering. Every pixel below
# source row 36 stays registered to the original furniture, actors and buttons.
func _ready() -> void:
	if not texture:
		return
	var source_size := texture.get_size()
	var source_scale := Layout.ART_SIZE.x / source_size.x
	patch_margin_top = 23
	patch_margin_bottom = int(source_size.y) - 36
	size = Layout.FRAME.size / source_scale
	scale = Vector2.ONE * source_scale
	position = Layout.FRAME.position
	mouse_filter = Control.MOUSE_FILTER_IGNORE
