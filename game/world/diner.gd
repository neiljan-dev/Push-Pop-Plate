extends Node2D

const Guest = preload("res://game/world/Customer.tscn")
const Queue = preload("res://game/model/queue.gd")
const Job = preload("res://game/model/cooking_job.gd")
const LINE_HEAD := Vector2(482, 377)
const WAIT_SPOTS := [Vector2(700, 427), Vector2(805, 427), Vector2(910, 427)]
const REGISTER_REACH := Rect2(408, 449, 188, 67)
const LINE_STEP := Vector2(45, 72)
var line := Queue.new()
var guests: Dictionary = {}
var slots := [-1, -1, -1]
var arrival_in := 0.5
var next_guest := 1

func _ready() -> void:
	Session.customer_resolved.connect(_on_resolved)

func _process(delta: float) -> void:
	if not Session.running:
		return
	var open := false
	for guest in guests.values():
		if guest.position.y < 163:
			open = true
			break
	$OpenDoor.visible = open
	arrival_in -= delta
	if arrival_in <= 0 and line.size() < 4:
		spawn_guest()
		arrival_in = maxf(2.0, Session.spawn_interval)

func spawn_guest(food := "") -> void:
	if line.size() >= 4:
		return
	var last = line.snapshot().back() if not line.is_empty() else null
	if last and last.position.y < 179:
		return
	var guest = Guest.instantiate()
	add_child(guest)
	guest.position = $Entrance.position
	guest.modulate.a = 0
	guest.setup(next_guest, Job.DISHES.pick_random() if food.is_empty() else food)
	guests[next_guest] = guest
	next_guest += 1
	line.enqueue(guest)
	guest.departed.connect(_on_departed)
	guest.abandoned_line.connect(_on_abandoned_line)
	_update_line()

func _update_line() -> void:
	var index := 0
	for guest in line.snapshot():
		if guest.state == guest.State.LINE:
			guest.queue_at(LINE_HEAD - LINE_STEP * index)
		index += 1

func prompt_at(point: Vector2) -> String:
	var ticket := Session.current()
	if not Session.hand.is_empty() and not ticket.is_empty():
		var guest = guests.get(ticket.customer)
		if guest and guest.state == guest.State.WAIT and guest.route.is_empty() and point.distance_to(guest.position) < 72:
			return "E   Serve #%02d  •  %s" % [ticket.id, ticket.dish]
	if REGISTER_REACH.has_point(point):
		if not line.is_empty() and line.front().state == line.front().State.LINE and line.front().route.is_empty():
			if slots.find(-1) < 0:
				return "Waiting area full"
			return "E   Take order"
		return "Cashier  •  Waiting for customer"
	return ""

func interact_at(point: Vector2) -> void:
	var action := prompt_at(point)
	if action.begins_with("E   Serve"):
		Session.deliver(Session.current().customer)
	elif action == "E   Take order":
		var guest = line.dequeue()
		var slot := slots.find(-1)
		slots[slot] = guest.number
		guest.wait_for_food(Session.take_order(guest.number, guest.desired, guest.line_patience), slot, WAIT_SPOTS[slot])
		Audio.cue("ticket")
		_update_line()

func _on_resolved(id: int, happy: bool) -> void:
	if guests.has(id):
		guests[id].react(happy)
		Audio.cue("success" if happy else "error")

func _on_abandoned_line(guest) -> void:
	line.withdraw(guest)
	_update_line()
	Session.notice.emit("A customer left the line.")

func _on_departed(guest) -> void:
	if guest.slot >= 0:
		slots[guest.slot] = -1
	guests.erase(guest.number)
