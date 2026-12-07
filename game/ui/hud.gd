extends Control

const UI = preload("res://game/ui/style.gd")
var current_label: Label
var patience: ProgressBar
var time_label: Label
var upcoming: Label
var hand_title: Label
var hand_label: Label
var hand_icon: TextureRect
var prompt: Label
var prompt_bg: Panel
var banner: Label
var banner_time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var active := UI.panel(self,Rect2(12,10,287,65),UI.DARK,UI.TEAL)
	UI.label(active,"ORDER QUEUE",Rect2(12,4,157,19),12,UI.AMBER)
	current_label = UI.label(active,"",Rect2(12,20,228,29),19)
	time_label = UI.label(active,"",Rect2(228,20,53,29),16,UI.AMBER)
	patience = ProgressBar.new()
	patience.show_percentage = false
	patience.add_theme_stylebox_override("background",UI.box(UI.INK,UI.INK,0))
	patience.add_theme_stylebox_override("fill",UI.box(Color("#90c88c"),UI.TEAL,0))
	UI.place(patience,active,Rect2(12,52,263,6))
	upcoming = UI.label(self,"",Rect2(16,76,400,23),14)
	upcoming.add_theme_constant_override("outline_size",4)
	upcoming.add_theme_color_override("font_outline_color",UI.INK)
	var hand := UI.panel(self,Rect2(779,10,199,60),UI.DARK,UI.TEAL)
	hand_title = UI.label(hand,"CARRYING",Rect2(12,3,112,21),12,UI.AMBER)
	hand_label = UI.label(hand,"",Rect2(12,22,143,32),17)
	hand_icon = UI.texture(hand, null, Rect2(137,12,54,38))
	prompt_bg = UI.panel(self,Rect2(0,0,240,34),UI.DARK,UI.AMBER)
	prompt = UI.label(prompt_bg,"",Rect2(8,0,224,34),15)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner = UI.label(self,"",Rect2(310,9,459,29),16,UI.CREAM)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_outline_color",UI.INK)
	banner.add_theme_constant_override("outline_size",5)
	Session.orders_changed.connect(sync)
	Session.notice.connect(announce)
	sync()

func sync() -> void:
	var ticket := Session.current()
	current_label.text = "No open tickets" if ticket.is_empty() else "#%02d   %s" % [ticket.id,ticket.dish]
	var queue := PackedStringArray()
	for upcoming_ticket in Session.orders.snapshot().slice(1):
		queue.append("#%02d %s" % [upcoming_ticket.id,upcoming_ticket.dish])
	upcoming.text = "" if queue.is_empty() else "Next   " + "   →   ".join(queue)
	hand_title.text = "CARRYING" if Session.hand.get("quality", true) else "POOR QUALITY"
	hand_label.text = "Empty" if Session.hand.is_empty() else Session.hand.dish
	hand_icon.texture = null if Session.hand.is_empty() else UI.dish_icon(Session.hand.dish)
	patience.visible = not ticket.is_empty()

func _process(delta: float) -> void:
	var ticket := Session.current()
	time_label.text = "" if ticket.is_empty() else "%ds" % ceili(ticket.left)
	if not ticket.is_empty():
		patience.value = 100.0*ticket.left/Session.patience_seconds
	banner_time = maxf(0.0,banner_time-delta)
	banner.modulate.a = minf(1,banner_time*3)

func hint(value: String, point: Vector2) -> void:
	prompt_bg.visible = not value.is_empty()
	if value.is_empty():
		return
	prompt.text = value
	var width := prompt.get_theme_font("font").get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+26
	prompt_bg.size.x = width
	prompt.size.x = width-16
	prompt_bg.position = Vector2(clampf(point.x-width/2,7,983-width),clampf(point.y-130,40,494))

func announce(message: String) -> void:
	banner.text = message
	banner_time = 3.5
	UI.appear(banner)
