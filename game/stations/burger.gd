extends "res://game/stations/station.gd"

const TEXTURES := ["top_bun","lettuce","patty","base_bun"]
const NAMES := ["Prep A","Prep B","Plate C"]
var chosen := -1
var controls: Array[Button] = []
var pictures: Array[Control] = []
var moving := false

func build() -> void:
	var ingredients := PackedStringArray()
	for layer in job.goal:
		ingredients.append(Job.LAYERS[layer])
	detail.text = "Plate C  •  bottom to top\n" + " → ".join(ingredients)
	UI.label(board,"Move the top ingredient",Rect2(0,0,570,34),21)
	UI.label(board,"Select a stack, then a destination. Smaller pieces go on top.",Rect2(0,37,575,28),15,UI.MUTED)
	for i in 3:
		UI.panel(board, Rect2(i*193,82,183,141), Color("#344542"), UI.TEAL)
		controls.append(UI.button(board,NAMES[i],Rect2(i*193,231,183,42),choose.bind(i)))
		# The whole platform is also clickable.
		var area := Button.new()
		area.flat = true
		area.focus_mode = Control.FOCUS_NONE
		area.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		UI.place(area,board,Rect2(i*193,82,183,141))
		area.pressed.connect(choose.bind(i))
	redraw_stacks()
	controls[0].grab_focus()
	feedback.text = "Build the recipe on Plate C."

func layer_rect(platform: int, level: int, layer: int) -> Rect2:
	var width := 76 + layer*22
	return Rect2(platform*193+(183-width)/2.0, 174-level*19, width, 40)

func redraw_stacks() -> void:
	for picture in pictures:
		picture.queue_free()
	pictures.clear()
	for i in 3:
		var layers: Array = job.stacks[i].layers()
		for level in layers.size():
			var layer: int = layers[level]
			var picture := UI.texture(board, UI.food(TEXTURES[layer]), layer_rect(i,level,layer))
			picture.stretch_mode = TextureRect.STRETCH_SCALE
			if chosen == i and level == layers.size()-1:
				picture.position.y -= 8
				picture.modulate = Color(1.22,1.22,0.92)
			pictures.append(picture)
		var suffix := ""
		if chosen == i:
			suffix = "  •  Selected"
		elif chosen >= 0:
			suffix = "  ✓" if job.can_move(chosen,i) else "  ×"
		controls[i].text = NAMES[i]+suffix

func choose(index: int) -> void:
	if moving or job.finished:
		return
	if chosen < 0:
		if job.stacks[index].is_empty():
			say("That platform is empty.", "error")
			return
		chosen = index
		say("Choose a destination for the " + Job.LAYERS[job.stacks[index].top()].to_lower() + ".")
	elif chosen == index:
		chosen = -1
	elif job.can_move(chosen,index):
		var source := chosen
		var layer: int = job.stacks[source].top()
		var start := layer_rect(source,job.stacks[source].layers().size()-1,layer)
		var end := layer_rect(index,job.stacks[index].layers().size(),layer)
		job.transfer(source,index)
		chosen = -1
		redraw_stacks()
		var offset: int = job.stacks[index].layers().size()-1
		for p in index:
			offset += job.stacks[p].layers().size()
		var target: Control = pictures[offset]
		target.position = start.position
		moving = true
		var tween := create_tween()
		tween.tween_property(target,"position",Vector2((start.position.x+end.position.x)/2,minf(start.position.y,end.position.y)-31),0.11)
		tween.tween_property(target,"position",end.position,0.13)
		tween.tween_callback(func(): moving = false)
		say("Top ingredient moved.")
		return
	else:
		say("That ingredient is too large for this stack.", "error")
	redraw_stacks()
