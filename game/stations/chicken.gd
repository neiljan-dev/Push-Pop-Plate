extends "res://game/stations/station.gd"

var images: Array[TextureRect] = []
var states: Array[Label] = []
var bars: Array[ProgressBar] = []
var coat_button: Button
var load_button: Button
var lift_button: Button
var count_label: Label
var ripple := 0.0

func build() -> void:
	detail.text = "%d baskets per order.\nLift each between %.1f and %.1f seconds for golden chicken." % [job.batch_count,job.fry_seconds,job.fry_seconds+job.gold_window]
	UI.label(board,"Fryer queue", Rect2(0,0,565,34),21)
	UI.label(board,"Coat, load at the back, then lift the oldest basket.", Rect2(0,37,570,27),15,UI.MUTED)
	var width := mini(180, 575/job.batch_count)
	for i in job.batch_count:
		var slot := UI.panel(board,Rect2(i*width,73,width-5,132),Color("#334743"),UI.TEAL)
		UI.label(slot, "FRONT" if i==0 else "POSITION %d" % (i+1), Rect2(9,4,width-18,20),12,UI.AMBER)
		images.append(UI.texture(slot, UI.food("raw"), Rect2(8,28,width-24,54)))
		states.append(UI.label(slot,"",Rect2(8,82,width-16,25),13))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = job.fry_seconds+job.gold_window
		UI.place(bar,slot,Rect2(8,112,width-22,7))
		bars.append(bar)
	coat_button = UI.button(board,"1   Coat",Rect2(0,225,176,44),_coat)
	load_button = UI.button(board,"2   Load",Rect2(190,225,176,44),_load)
	lift_button = UI.button(board,"3   Lift front",Rect2(380,225,190,44),_lift)
	count_label = UI.label(board,"",Rect2(0,272,570,28),14,UI.MUTED)
	coat_button.grab_focus()
	feedback.text = "Each basket starts cooking as soon as you load it."

func _coat() -> void:
	if job.coat():
		say("Chicken coated. Load a basket when ready.")

func _load() -> void:
	if job.load_basket(Session.clock):
		say("Basket %d joined the back." % job.loaded,"fry")

func _lift() -> void:
	var result := job.lift(Session.clock)
	if result != "":
		say("Basket %d lifted   •   %s" % [job.lifted,result],"success" if result=="Golden" else "error")

func refresh(delta: float) -> void:
	ripple += delta * 8
	var baskets := job.baskets.snapshot()
	for i in images.size():
		images[i].visible = i < baskets.size()
		bars[i].value = 0
		if i >= baskets.size():
			states[i].text = "Empty"
			continue
		var basket: Dictionary = baskets[i]
		var age: float = Session.clock-basket.since
		var state := job.cooking_state(basket, Session.clock)
		var key: String = {"Undercooked":"raw","Golden":"golden","Burnt":"burnt"}[state]
		images[i].texture = UI.food(key)
		images[i].position.y = 28+roundf(sin(ripple+i)*1.5)
		states[i].text = "%s  %.1fs" % [state,age]
		bars[i].value = age
	coat_button.disabled = job.coated+job.loaded >= job.batch_count
	load_button.disabled = job.coated == 0
	lift_button.disabled = job.baskets.is_empty()
	count_label.text = "%d coated     •     %d/%d lifted" % [job.coated, job.lifted, job.batch_count]
