extends Node2D

const BURGER = preload("res://game/stations/Burger.tscn")
const CHICKEN = preload("res://game/stations/Chicken.tscn")
const PIZZA = preload("res://game/stations/Pizza.tscn")
const STATIONS := {"Burger": ["Burger",BURGER], "Fried Chicken": ["FriedChicken",CHICKEN], "Pizza": ["Pizza",PIZZA]}

@export_range(0.1, 1.0, 0.05) var kitchen_entry_delay := 0.3
@onready var diner_pad: CollisionShape2D = $Diner/Passage/Shape
@onready var diner := $Diner
@onready var kitchen := $Kitchen
@onready var chef := $Diner/Chef
@onready var hud := $Interface/HUD
var in_kitchen := false
var transitioning := false
var station: Control
var touch_controls: Node2D
var pad_time := 0.0
var pad_armed := true

func _ready() -> void:
	Session.new_shift()
	if OS.has_feature("mobile") or "--touch-controls" in OS.get_cmdline_user_args():
		touch_controls = preload("res://game/ui/touch_controls.gd").new()
		touch_controls.connect("interact", _interact)
		$Interface.add_child(touch_controls)
	$Interface/Fade.color.a = 1.0
	create_tween().tween_property($Interface/Fade,"color:a",0.0,0.24)
	chef.position = diner.get_node("Spawn").position
	kitchen.hide()
	kitchen.get_node("Solids").collision_layer = 0
	kitchen.get_node("Passage").body_entered.connect(_kitchen_exit_entered)
	hud.announce("Take orders at the register   •   E to interact")

func _physics_process(delta: float) -> void:
	if in_kitchen or transitioning or station:
		return
	var feet_center := diner_pad.to_local(chef.global_position)
	if not diner_pad.shape.get_rect().has_point(feet_center):
		pad_time = 0.0
		pad_armed = true
	elif pad_armed:
		pad_time += delta
		if pad_time + 0.000001 >= kitchen_entry_delay:
			_start_transition()

func _kitchen_exit_entered(body: Node2D) -> void:
	if body == chef and in_kitchen and not transitioning and not station:
		_start_transition()

func _start_transition() -> void:
	transitioning = true
	pad_time = 0.0
	pad_armed = false
	chef.controls_enabled = false
	_transition.call_deferred()

func _transition() -> void:
	var fade: ColorRect = $Interface/Fade
	var tween := create_tween()
	tween.tween_property(fade,"color:a",1.0,0.14)
	await tween.finished
	in_kitchen = not in_kitchen
	diner.visible = not in_kitchen
	kitchen.visible = in_kitchen
	diner.get_node("Solids").collision_layer = 0 if in_kitchen else 1
	kitchen.get_node("Solids").collision_layer = 1 if in_kitchen else 0
	var room: Node2D = kitchen if in_kitchen else diner
	chef.set_collision_mask_value(3, not in_kitchen)
	chef.reparent(room,false)
	chef.position = room.get_node("Spawn" if in_kitchen else "ReturnSpawn").position
	var reveal := create_tween()
	reveal.tween_property(fade,"color:a",0.0,0.16)
	await reveal.finished
	transitioning = false
	chef.controls_enabled = true

func nearby_station() -> String:
	for dish in STATIONS:
		if chef.position.distance_to(kitchen.get_node(STATIONS[dish][0]).position) <= 69:
			return dish
	return ""

func _process(_delta: float) -> void:
	if touch_controls:
		touch_controls.visible = not transitioning and not is_instance_valid(station)
	if transitioning or station:
		hud.hint("",chef.position)
		return
	var hint := ""
	if in_kitchen:
		var dish := nearby_station()
		if dish != "":
			hint = "E   " + dish + " station"
		elif not Session.hand.is_empty():
			hint = "Return through the glowing doorway"
	else:
		hint = diner.prompt_at(chef.position)
		if hint.is_empty() and not Session.hand.is_empty():
			hint = "Serve customer #%02d" % Session.hand.order
		elif hint.is_empty() and not Session.current().is_empty() and chef.position.y > 462:
			hint = "Enter the glowing kitchen doorway"
	hud.hint(hint.replace("E   ", "USE   ") if touch_controls else hint,chef.position)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	_interact()
	get_viewport().set_input_as_handled()

func _interact() -> void:
	if transitioning or station:
		return
	if in_kitchen:
		var dish := nearby_station()
		if dish == "":
			return
		if Session.begin(dish):
			station = STATIONS[dish][1].instantiate()
			chef.controls_enabled = false
			$Interface.add_child(station)
			station.closed.connect(_closed)
		elif not Session.hand.is_empty():
			hud.announce("Deliver the plate you are carrying first.")
		elif Session.current().is_empty():
			hud.announce("Take an order at the diner register first.")
		else:
			hud.announce("Next ticket needs the %s station." % Session.current().dish)
	else:
		diner.interact_at(chef.position)

func _closed() -> void:
	station = null
	chef.controls_enabled = true
