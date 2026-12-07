extends Node

signal orders_changed
signal customer_resolved(customer_id: int, happy: bool)
signal notice(message: String)
signal plated(dish: String)

const Queue = preload("res://game/model/queue.gd")
const Job = preload("res://game/model/cooking_job.gd")

@export var spawn_interval := 8.0
@export var patience_seconds := 165.0
@export var fry_seconds := 4.0
@export var golden_window := 4.5
@export var bake_seconds := 2.5
@export_range(2, 5) var chicken_batches := 3
@export_range(3, 4) var burger_layers := 3

var orders := Queue.new()
var hand: Dictionary = {}
var next_id := 1
var clock := 0.0
var running := false
var sound_on := true

func new_shift() -> void:
	orders = Queue.new()
	hand.clear()
	clock = 0.0
	next_id = 1
	running = true

func take_order(customer: int, food: String, remaining := -1.0) -> Dictionary:
	var job := Job.new(food, chicken_batches, fry_seconds, golden_window, bake_seconds, burger_layers, randi_range(0, 2))
	var ticket := {"id": next_id, "customer": customer, "dish": food, "left": patience_seconds if remaining < 0 else remaining,
		"status": "Waiting", "complete": false, "job": job}
	next_id += 1
	orders.enqueue(ticket)
	orders_changed.emit()
	notice.emit("Ticket #%02d   •   %s" % [ticket.id, food])
	return ticket

func current() -> Dictionary:
	return {} if orders.is_empty() else orders.front()

func begin(food: String) -> bool:
	if orders.is_empty() or not hand.is_empty() or current().dish != food:
		return false
	current().status = "Cooking"
	orders_changed.emit()
	return true

func _process(delta: float) -> void:
	if not running:
		return
	clock += delta
	for ticket in orders.snapshot():
		ticket.left -= delta
		if ticket.left <= 0:
			_resolve(ticket, false, "Expired")
	var ticket := current()
	if ticket.is_empty() or ticket.status != "Cooking":
		return
	ticket.job.tick(delta)
	if ticket.job.finished:
		ticket.status = "Ready"
		hand = {"order": ticket.id, "dish": ticket.dish, "quality": ticket.job.quality}
		plated.emit(ticket.dish)
		orders_changed.emit()
		notice.emit("%s plated   •   Deliver ticket #%02d" % [ticket.dish, ticket.id])

func deliver(customer: int) -> bool:
	var ticket := current()
	if ticket.is_empty() or hand.is_empty() or ticket.customer != customer:
		return false
	var happy: bool = hand.order == ticket.id and hand.dish == ticket.dish and hand.quality and ticket.left > 0
	_resolve(ticket, happy, "Served" if happy else "Disappointed")
	return true

func _resolve(ticket: Dictionary, happy: bool, status: String) -> void:
	ticket.status = status
	ticket.complete = happy
	if not hand.is_empty() and hand.order == ticket.id:
		hand.clear()
	if ticket == current():
		orders.dequeue()
	else:
		orders.withdraw(ticket)
	customer_resolved.emit(ticket.customer, happy)
	orders_changed.emit()
	notice.emit("Ticket #%02d   •   %s" % [ticket.id, status])
