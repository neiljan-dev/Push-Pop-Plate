extends "res://game/stations/station.gd"

var lane: Control
var belt_items: Array[Control] = []
var ingredients: Array[Button] = []
var bake_button: Button
var oven: ProgressBar
var oven_label: Label

func build() -> void:
	UI.label(board,"Topping belt",Rect2(0,0,565,34),21)
	UI.label(board,"Build the front dough. Click a topping again to remove it.",Rect2(0,35,570,28),15,UI.MUTED)
	lane = UI.panel(board,Rect2(0,68,575,98),Color("#334743"),UI.TEAL)
	lane.clip_contents = true
	for i in Job.TOPPINGS.size():
		var ingredient: String = Job.TOPPINGS[i]
		ingredients.append(UI.button(board,ingredient,Rect2((i%3)*122,180+(i/3)*43,117,38),toggle.bind(ingredient)))
	bake_button = UI.button(board,"Bake front",Rect2(385,181,183,50),bake)
	oven = ProgressBar.new()
	oven.show_percentage = false
	oven.max_value = job.bake_seconds
	UI.place(oven,board,Rect2(385,238,183,10))
	oven_label = UI.label(board,"",Rect2(0,265,574,34),15,UI.MUTED)
	rebuild_belt(false)
	ingredients[0].grab_focus()
	feedback.text = "Match the front ticket to send it into the oven."

func rebuild_belt(advance: bool) -> void:
	for item in belt_items:
		item.queue_free()
	belt_items.clear()
	var doughs := job.belt.snapshot()
	for i in doughs.size():
		var pizza: Dictionary = doughs[i]
		var group := Control.new()
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(group,lane,Rect2(i*189,0,189,98))
		belt_items.append(group)
		var top := UI.label(group,("FRONT  •  " if i==0 else "")+pizza.recipe,Rect2(0,1,189,23),13,UI.AMBER if i==0 else UI.MUTED)
		top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.texture(group,UI.food("dough"),Rect2(39,23,111,64))
		for ingredient in Job.TOPPINGS:
			if ingredient in pizza.added:
				UI.texture(group,UI.food("tomato" if ingredient == "Tomato sauce" else ingredient.to_lower()),Rect2(39,23,111,64))
		if advance:
			group.position.x += 189
			group.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(group,"position:x",float(i*189),0.28)
	if not job.belt.is_empty():
		var front: Dictionary = job.belt.front()
		recipe.text = front.recipe
		detail.text = "Front recipe\n" + "  +  ".join(Job.PIZZAS[front.recipe])
		for i in ingredients.size():
			ingredients[i].text = ("✓ " if Job.TOPPINGS[i] in front.added else "")+Job.TOPPINGS[i]
	else:
		recipe.text = "In the oven"
		detail.text = "The last pizza is baking."

func toggle(ingredient: String) -> void:
	job.toggle_topping(ingredient)
	rebuild_belt(false)
	say("Toppings updated.")

func bake() -> void:
	if job.bake_front():
		rebuild_belt(true)
		say("Recipe matched. Baking " + job.baking + ".", "ticket")
	else:
		say("Check the recipe. Add missing toppings or remove extras.", "error")

func refresh(_delta: float) -> void:
	bake_button.disabled = job.oven_left > 0 or job.belt.is_empty()
	for button in ingredients:
		button.disabled = job.belt.is_empty()
	oven.value = job.bake_seconds-job.oven_left if job.oven_left > 0 else 0.0
	oven_label.text = "%d/%d baked    •    " % [job.baked,job.recipes.size()] + ("Oven ready" if job.oven_left <= 0 else "%s baking  %.1fs" % [job.baking,job.oven_left])
