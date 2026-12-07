extends Control

const UI = preload("res://game/ui/style.gd")
const ReferenceArt = preload("res://game/ui/reference_art.gd")
const MENU = preload("res://assets/screens/MainMenu.png")
const START = preload("res://assets/screens/Start.png")
const MENU_ITEMS := ["Start", "Options", "How to play", "Credits", "Quit"]
const WIDTHS := [164, 220, 344, 215, 144]
var on_menu := false
var starting := false
var modal: Control
var buttons: Array[Button] = []
var screen: NinePatchRect

func _ready() -> void:
	Session.running = false
	screen = ReferenceArt.new()
	# The PSD lettering is antialiased. Preserve those edges at fractional window scales.
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	screen.texture = START
	add_child(screen)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed)
	if not on_menu and pressed:
		get_viewport().set_input_as_handled()
		_show_menu()
	elif modal and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_modal()

func _show_menu() -> void:
	on_menu = true
	screen.texture = MENU
	UI.appear(screen)
	for i in MENU_ITEMS.size():
		var button := Button.new()
		button.tooltip_text = MENU_ITEMS[i]
		button.accessibility_name = MENU_ITEMS[i]
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		for state in ["hover", "focus", "pressed"]:
			var fill := Color(1,0.89,0.62,0.19 if state == "pressed" else 0.08)
			button.add_theme_stylebox_override(state, UI.box(fill, Color("#f3d59899"), 2))
		UI.place(button, self, Rect2((990-WIDTHS[i])/2.0,130+i*55,WIDTHS[i],49))
		button.pressed.connect(_select.bind(i))
		buttons.append(button)

func _select(index: int) -> void:
	if modal or starting:
		return
	Audio.cue("tap")
	if index == 0:
		starting = true
		var shade := ColorRect.new()
		shade.color = Color(0.08,0.12,0.11,0)
		UI.place(shade,self,Display.FRAME)
		var fade := create_tween()
		fade.tween_property(shade,"color:a",1.0,0.18)
		await fade.finished
		get_tree().change_scene_to_file("res://game/world/Shift.tscn")
	elif index == 4:
		get_tree().quit()
	else:
		_dialog(index)

func _dialog(index: int) -> void:
	for b in buttons:
		b.disabled = true
	var shade := ColorRect.new()
	shade.color = Color("#162320bd")
	UI.place(shade, self, Display.FRAME)
	modal = shade
	var panel := UI.panel(shade, Rect2((Display.FRAME.size - Vector2(466,324)) * 0.5, Vector2(466,324)), UI.DARK, UI.AMBER)
	UI.label(panel, MENU_ITEMS[index].to_upper(), Rect2(26,17,414,40),27,UI.AMBER)
	if index == 1:
		var sound := UI.button(panel, "", Rect2(28,88,410,46), _toggle_sound)
		sound.name = "Sound"
		sound.text = _sound_label()
		if not OS.has_feature("mobile"):
			UI.button(panel, "Toggle fullscreen   •   F11", Rect2(28,146,410,46), Display.toggle_fullscreen)
	elif index == 2:
		var help := UI.label(panel, "Move with WASD or arrows. Press E at the till to take a ticket. Walk into the glowing kitchen doorway.\n\nCook the oldest ticket first. Press E at its station. Click the controls, or use Tab and Enter. Esc saves your station progress. Return and press E beside the matching customer.", Rect2(28,67,410,184),16)
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if OS.has_feature("mobile"):
			help.text = "Hold the arrow pads to move. Tap USE at the till, a cooking station, or a waiting customer. Stand inside the glowing doorway to change rooms.\n\nCook the oldest ticket first. Tap the station controls to cook, then carry the plate back to the matching customer."
	else:
		UI.label(panel,"PUSH, POP & PLATE\n\nCMSC 123 Project\nOriginal restaurant art and character animations\nfrom the project’s design collection.",Rect2(28,70,410,169),17)
	var back := UI.button(panel, "Back to menu", Rect2(28,259,410,41), _close_modal)
	back.grab_focus()
	UI.appear(panel)

func _sound_label() -> String:
	return "Sound effects   •   " + ("On" if Session.sound_on else "Off")

func _toggle_sound() -> void:
	Session.sound_on = not Session.sound_on
	var button: Button = modal.find_child("Sound",true,false)
	button.text = _sound_label()
	Audio.cue("tap")

func _close_modal() -> void:
	modal.queue_free()
	modal = null
	for b in buttons:
		b.disabled = false
	buttons[0].grab_focus()
