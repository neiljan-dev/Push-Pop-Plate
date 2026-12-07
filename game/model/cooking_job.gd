class_name CookingJob
extends RefCounted

const Stack = preload("res://game/model/ingredient_stack.gd")
const Queue = preload("res://game/model/queue.gd")
const BURGER := "Burger"
const CHICKEN := "Fried Chicken"
const PIZZA := "Pizza"
const DISHES := [BURGER, CHICKEN, PIZZA]
const LAYERS := ["Top bun", "Lettuce", "Patty", "Base bun"]
const TOPPINGS := ["Tomato sauce", "Cheese", "Basil", "Pepperoni", "Peppers", "Olives"]
const PIZZAS := {
	"Margherita": ["Tomato sauce", "Cheese", "Basil"],
	"Pepperoni": ["Tomato sauce", "Cheese", "Pepperoni"],
	"Veggie": ["Tomato sauce", "Cheese", "Peppers", "Olives"]
}

var dish: String
var stacks: Array = []
var goal: Array[int] = []
var baskets := Queue.new()
var belt := Queue.new()
var recipes: Array = []
var coated := 0
var loaded := 0
var lifted := 0
var baked := 0
var oven_left := 0.0
var baking := ""
var quality := true
var finished := false
var batch_count: int
var fry_seconds: float
var gold_window: float
var bake_seconds: float

func _init(food: String, batch: int, cook: float, window: float, bake: float, layers: int, rotation: int) -> void:
	dish = food
	batch_count = maxi(2, batch)
	fry_seconds = cook
	gold_window = window
	bake_seconds = bake
	if dish == BURGER:
		stacks = [Stack.new(), Stack.new(), Stack.new()]
		# Any descending tower on A can be transferred to an empty C with B as a spare.
		goal.assign([3, 2, 0] if layers <= 3 else [3, 2, 1, 0])
		for layer in goal:
			assert(stacks[0].is_empty() or stacks[0].top() > layer)
			stacks[0].push(layer)
		assert(stacks[0].layers() == goal and stacks[1].is_empty() and stacks[2].is_empty())
	elif dish == PIZZA:
		var names := PIZZAS.keys()
		for i in names.size():
			var recipe: String = names[(i + rotation) % names.size()]
			recipes.append(recipe)
			belt.enqueue({"recipe": recipe, "added": []})

func can_move(source: int, dest: int) -> bool:
	if finished or source == dest or source < 0 or dest < 0 or source >= stacks.size() or dest >= stacks.size():
		return false
	return not stacks[source].is_empty() and (stacks[dest].is_empty() or stacks[source].top() < stacks[dest].top())

func transfer(source: int, dest: int) -> bool:
	if not can_move(source, dest):
		return false
	stacks[dest].push(stacks[source].pop())
	finished = stacks[2].layers() == goal
	return true

func coat() -> bool:
	if dish != CHICKEN or coated + loaded >= batch_count:
		return false
	coated += 1
	return true

func load_basket(now: float) -> bool:
	if coated == 0:
		return false
	coated -= 1
	loaded += 1
	baskets.enqueue({"number": loaded, "since": now})
	return true

func cooking_state(basket: Dictionary, now: float) -> String:
	var age: float = now - basket.since
	if age < fry_seconds:
		return "Undercooked"
	if age <= fry_seconds + gold_window:
		return "Golden"
	return "Burnt"

func lift(now: float) -> String:
	if baskets.is_empty():
		return ""
	var result := cooking_state(baskets.front(), now)
	baskets.dequeue()
	lifted += 1
	quality = quality and result == "Golden"
	finished = lifted == batch_count
	return result

func toggle_topping(ingredient: String) -> void:
	if belt.is_empty() or ingredient not in TOPPINGS:
		return
	var added: Array = belt.front().added
	if ingredient in added:
		added.erase(ingredient)
	else:
		added.append(ingredient)

func bake_front() -> bool:
	if belt.is_empty() or oven_left > 0:
		return false
	var pizza: Dictionary = belt.front()
	var required: Array = PIZZAS[pizza.recipe]
	if required.size() != pizza.added.size():
		return false
	for ingredient in required:
		if ingredient not in pizza.added:
			return false
	baking = belt.dequeue().recipe
	oven_left = bake_seconds
	return true

func tick(delta: float) -> void:
	if oven_left > 0:
		oven_left = maxf(0, oven_left - delta)
		if oven_left == 0:
			baked += 1
			baking = ""
			finished = belt.is_empty()
