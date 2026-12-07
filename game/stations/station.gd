extends Control

signal closed
const UI = preload("res://game/ui/style.gd")
const Job = preload("res://game/model/cooking_job.gd")
var ticket: Dictionary
var job: CookingJob
var board: Control
var recipe: Label
var detail: Label
var patience: Label
var feedback: Label
var done_timer := -1.0
var active := true

func _ready() -> void:
	ticket = Session.current()
	job = ticket.job
	var veil := ColorRect.new()
	veil.color = Color("#14211fd4")
	UI.place(veil, self, Display.FRAME)
	var frame := UI.panel(self, Rect2(Display.FRAME.get_center() - Vector2(443,214), Vector2(886,428)), UI.DARK, UI.AMBER)
	UI.label(frame, job.dish.to_upper() + " STATION", Rect2(24,12,622,40), 25)
	UI.button(frame, "Close" if OS.has_feature("mobile") else "Esc   Close", Rect2(748,14,116,38), dismiss)
	var paper := UI.panel(frame, Rect2(22,68,239,302), UI.PAPER, Color("#ad8657"))
	UI.label(paper, "ORDER   /   %02d" % ticket.id, Rect2(16,10,210,28), 15, UI.INK)
	UI.texture(paper, UI.dish_icon(job.dish), Rect2(65,39,105,72))
	recipe = UI.label(paper, job.dish, Rect2(16,111,208,38), 22, UI.INK)
	detail = UI.label(paper, "", Rect2(16,151,207,105), 15, UI.INK)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	patience = UI.label(paper, "", Rect2(16,260,212,32), 16, Color("#844630"))
	board = Control.new()
	UI.place(board, frame, Rect2(281,70,579,302))
	feedback = UI.label(frame, "", Rect2(24,377,836,37), 16, UI.AMBER)
	build()
	UI.appear(frame)

func build() -> void:
	pass

func refresh(_delta: float) -> void:
	pass

func say(message: String, cue := "tap") -> void:
	feedback.text = message
	Audio.cue(cue)

func _process(delta: float) -> void:
	if not active or not job:
		return
	if ticket.status in ["Expired","Disappointed","Served"]:
		dismiss()
		return
	patience.text = "Patience     %ds" % ceili(ticket.left)
	refresh(delta)
	if job.finished:
		if done_timer < 0:
			done_timer = 1.15
			say("Plated!  Return through the glowing doorway to serve #%02d." % ticket.id, "success")
			var pulse := recipe.create_tween()
			pulse.tween_property(recipe,"modulate",Color("#d69940"),0.18)
			pulse.tween_property(recipe,"modulate",Color.WHITE,0.35)
		else:
			done_timer -= delta
			if done_timer <= 0:
				dismiss()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismiss()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		dismiss()

func dismiss() -> void:
	if active:
		active = false
		closed.emit()
		queue_free()
