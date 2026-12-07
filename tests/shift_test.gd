extends Node

const Job = preload("res://game/model/cooking_job.gd")
var game
var checks := 0
var failures := 0
var elapsed := 0.0
var screenshots := false
var display_checks := false

func _ready() -> void:
	run.call_deferred()

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > 240:
		push_error("Test timed out")
		get_tree().quit(2)

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func snap(name_: String) -> void:
	if screenshots:
		await frames(12)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.godot/check-"+name_+".png")

func key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		get_viewport().push_input(event)

func click_art(point: Vector2) -> void:
	# Inject client-area pixels, as a mouse would, independently of the Control layout.
	var client_size := Vector2(get_window().size)
	var scale_factor := minf(client_size.x / Display.FRAME.size.x, client_size.y / Display.FRAME.size.y)
	var offset := (client_size - Display.FRAME.size * scale_factor) / 2.0
	var pixel := offset + (point - Display.FRAME.position) * scale_factor
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pixel
		event.global_position = pixel
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event)

func interact() -> void:
	if "--touch-controls" in OS.get_cmdline_user_args():
		touch(Vector2(918, 473), true)
		touch(Vector2(918, 473), false)
	else:
		key(KEY_E)
	await frames(2)

func touch(point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = get_viewport().get_final_transform() * (get_window().global_canvas_transform * point)
	event.pressed = pressed
	get_viewport().push_input(event)

func walk(action: String, ticks: int) -> void:
	Input.action_press(action)
	await frames(ticks)
	Input.action_release(action)
	await frames(2)

func walk_to(point: Vector2) -> void:
	for i in 300:
		var diff: Vector2 = point-game.chef.position
		for pair in [["move_left",-diff.x],["move_right",diff.x],["move_up",-diff.y],["move_down",diff.y]]:
			if pair[1] > 2:
				Input.action_press(pair[0])
			else:
				Input.action_release(pair[0])
		if diff.length() < 4.0 or game.transitioning:
			break
		await frames(1)
	for action in ["move_left","move_right","move_up","move_down"]:
		Input.action_release(action)
	await frames(2)
	check(game.transitioning or game.chef.position.distance_to(point)<5,"Walk blocked toward %s from %s" % [point,game.chef.position])

func portal_and_furniture() -> void:
	# Cross below the cashier's right leg and skim the lit pad with the side of the feet.
	await walk_to(Vector2(640, 506))
	await walk_to(Vector2(640, 528))
	await walk_to(Vector2(623, 529))
	await frames(36)
	var feet = game.chef.get_node("Feet")
	check(feet.shape.collide(feet.global_transform, game.diner_pad.shape, game.diner_pad.global_transform), "Footprint grazes the edge in this test")
	check(not game.in_kitchen and not game.transitioning, "Grazing the pad on the right leaves the chef in the diner")
	await walk_to(Vector2(575, 519))
	await walk_to(Vector2(575, 534))
	await frames(5)
	check(game.pad_time > 0 and game.pad_time < game.kitchen_entry_delay, "Brief center entry begins the dwell")
	await walk_to(Vector2(575, 516))
	await frames(28)
	check(game.pad_time == 0 and not game.in_kitchen, "Leaving early cancels the dwell")
	await walk_to(Vector2(677, 499))
	await walk_to(Vector2(677, 300))
	await walk_to(Vector2(807, 300))
	Input.action_press("move_up")
	await frames(4)
	check(game.chef.sprite.animation == &"walk_up", "Enlarged chef plays the walking animation")
	Input.action_release("move_up")
	await walk("move_up", 20)
	check(absf(game.chef.position.y - 276) < 1.0 and game.chef.sprite.animation == &"idle", "Feet collide with the bench and the chef returns to idle (y=%.3f, %s)" % [game.chef.position.y, game.chef.sprite.animation])
	await snap("in-front-of-table")
	await walk_to(Vector2(679, 296))
	await walk_to(Vector2(678, 228))
	await walk_to(Vector2(807, 228))
	check(game.chef.position.y < game.diner.get_node("table_r1").position.y, "Chef reaches rear side of the table")
	await snap("behind-table")
	await walk_to(Vector2(678, 228))
	await walk_to(Vector2(678, 499))
	await walk_to(Vector2(490, 499))
	await walk_to(Vector2(490, 475))

func display_modes(title: Control) -> void:
	var window := get_window()
	var original := Rect2i(window.position, window.size)
	check(window.content_scale_size == Vector2i(1920, 1080), "Native design size is 1920 by 1080")
	for resolution in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1024, 768)]:
		window.size = resolution
		await frames(12)
		await RenderingServer.frame_post_draw
		var drawn := window.get_texture().get_image().get_size()
		var expected_height: int = resolution.x * 9 / 16
		check(drawn == Vector2i(resolution.x, expected_height), "Proportional rendered area at %s (actual %s)" % [resolution, drawn])
		await snap("title-%dx%d" % [resolution.x, resolution.y])
	window.size = original.size
	window.position = original.position
	await frames(8)
	key(KEY_F11)
	await frames(12)
	check(window.mode == Window.MODE_FULLSCREEN and not title.on_menu, "F11 enters fullscreen without advancing the title")
	await snap("title-fullscreen")
	key(KEY_F11)
	await frames(12)
	check(window.mode == Window.MODE_WINDOWED and window.size == original.size and window.position == original.position, "F11 restores the previous window rectangle")

func go_kitchen() -> void:
	await walk_to(Vector2(565,515))
	await walk("move_down",7)
	await frames(48)
	check(game.in_kitchen,"Diner portal entered")
	check(game.chef.position.distance_to(game.kitchen.get_node("Spawn").position)<12,"Kitchen spawn clear of portal")

func go_diner() -> void:
	await walk_to(Vector2(575,274))
	await walk_to(Vector2(575,147))
	await frames(26)
	check(not game.in_kitchen,"Kitchen portal returned to diner")
	await frames(26)
	check(not game.in_kitchen and not game.transitioning and game.pad_time == 0, "Return spawn stays clear of the diner trigger")

func serve_front() -> void:
	var order := Session.current()
	var guest = game.diner.guests[order.customer]
	await walk_to(Vector2(677,495))
	await walk_to(Vector2(guest.wait_point.x,463))
	await interact()
	check(order.status in ["Served","Disappointed"],"Serve through proximity prompt")
	check(guest.sprite.animation == ("happy" if order.complete else "angry"),"Correct reaction animation")
	await walk_to(Vector2(678,500))
	await walk_to(Vector2(570,503))

func multiple_dishes() -> void:
	var before: float = Session.current().left
	await go_kitchen()
	await snap("kitchen")
	await walk_to(Vector2(703,366))
	await interact()
	check(game.station == null,"Later fryer ticket cannot be started")
	await walk_to(Vector2(571,275))
	await walk_to(Vector2(383,244))
	await interact()
	check(game.station != null,"Grill opens Burger")
	if not game.station:
		return
	if display_checks:
		key(KEY_F11)
		await frames(12)
		check(get_window().mode == Window.MODE_FULLSCREEN and game.station.job == Session.current().job, "F11 keeps the open station and order in fullscreen")
		await snap("burger-fullscreen")
		key(KEY_F11)
		await frames(12)
		check(get_window().mode == Window.MODE_WINDOWED and game.station != null, "Station stays open when returning to windowed mode")
	await snap("burger")
	var puzzle = game.station.job
	if display_checks:
		click_art(game.station.controls[0].get_global_rect().get_center())
		click_art(game.station.controls[2].get_global_rect().get_center())
	else:
		game.station.controls[0].pressed.emit()
		game.station.controls[2].pressed.emit()
	await frames(18)
	check(not puzzle.can_move(0,2),"Large ingredient cannot cover small ingredient")
	key(KEY_ESCAPE)
	await frames(2)
	check(game.station == null and not puzzle.stacks[2].is_empty(),"Closing station preserves stacks")
	await interact()
	for move in [[0,1],[2,1],[0,2],[1,0],[1,2],[0,2]]:
		game.station.controls[move[0]].pressed.emit()
		game.station.controls[move[1]].pressed.emit()
		await frames(17)
	await frames(76)
	check(Session.hand.get("dish")=="Burger","Solved tower goes to hand")
	check(Session.current().left < before-2.0,"Patience elapsed in kitchen and minigame")
	check(not Session.deliver(2),"Later customer cannot claim first plate")
	await go_diner()
	await serve_front()
	check(Session.current().dish=="Fried Chicken","Serving burger advances FIFO")

	await go_kitchen()
	await walk_to(Vector2(701,366))
	await interact()
	var fryer = game.station
	if not fryer:
		check(false,"Fryer opens")
		return
	for i in 3:
		fryer.coat_button.pressed.emit()
		fryer.load_button.pressed.emit()
		await frames(8)
	check(fryer.job.baskets.size()==3,"Three simultaneous baskets")
	await snap("fryer")
	await frames(245)
	for i in 3:
		check(fryer.job.baskets.front().number==i+1,"Oldest basket lifts first")
		fryer.lift_button.pressed.emit()
	await frames(82)
	check(Session.hand.get("quality",false),"Golden batch passes quality inspection")
	await go_diner()
	await serve_front()
	check(Session.current().dish=="Pizza","Chicken handoff advances to pizza")

	await go_kitchen()
	await walk_to(Vector2(565,376))
	await walk_to(Vector2(376,376))
	await interact()
	var oven = game.station
	if not oven:
		check(false,"Pizza station opens")
		return
	var recipes: Array = oven.job.recipes.duplicate()
	for name_ in recipes:
		var front: Dictionary = oven.job.belt.front()
		check(front.recipe==name_,"Pizza conveyor maintains arrival order")
		oven.toggle("Olives")
		oven.bake()
		check(oven.job.belt.front()==front,"Incorrect toppings stay at the front")
		oven.toggle("Olives")
		for topping in Job.PIZZAS[name_]:
			oven.ingredients[Job.TOPPINGS.find(topping)].pressed.emit()
		if name_==recipes[0]:
			await snap("pizza")
		oven.bake_button.pressed.emit()
		check(oven.job.baking==name_,"Correct pizza moves into oven")
		await frames(155)
	await frames(80)
	check(Session.hand.get("dish")=="Pizza","Completed pizza ticket is carried")
	await go_diner()
	await serve_front()
	check(Session.orders.is_empty(),"All three FIFO deliveries cleared")
	await frames(520)
	check(game.diner.guests.is_empty(),"Served customers exit and free their slots")

func interrupted_service() -> void:
	game.diner.arrival_in = 0
	await frames(2)
	game.diner.arrival_in = 999
	check(game.diner.line.size()==1,"New arrival spawns after the previous customers leave")
	var guest = game.diner.line.front()
	guest.desired = Job.PIZZA
	await frames(190)
	await walk_to(Vector2(491,477))
	await interact()
	var ticket := Session.current()
	check(ticket.dish==Job.PIZZA and ticket.left<Session.patience_seconds,"Queue patience carries into the ticket")
	await go_kitchen()
	await walk_to(Vector2(565,376))
	await walk_to(Vector2(376,376))
	await interact()
	game.station.toggle("Tomato sauce")
	key(KEY_ESCAPE)
	await frames(2)
	await go_diner()
	await go_kitchen()
	await walk_to(Vector2(565,376))
	await walk_to(Vector2(376,376))
	await interact()
	check(game.station.job.belt.front().added==["Tomato sauce"],"Pizza progress survives a round trip through both doors")
	ticket.left = 0.07
	await frames(9)
	check(game.station==null and Session.current().is_empty(),"Expiry closes active station and releases input")
	check(guest.sprite.animation=="angry","Kitchen timeout triggers offscreen customer reaction")
	await go_diner()
	await frames(510)
	check(game.diner.guests.is_empty(),"Impatient customer leaves the diner")
	game.diner.spawn_guest(Job.BURGER)
	await frames(78)
	game.diner.spawn_guest(Job.PIZZA)
	await frames(140)
	var abandoned = game.diner.line.front()
	abandoned.line_patience = 0.04
	await frames(165)
	check(game.diner.line.size()==1 and game.diner.line.front().desired==Job.PIZZA,"Unanswered customer withdraws without blocking the till")
	await frames(350)
	check(game.diner.guests.size()==1,"Unserved guest exits without releasing another customer's seat")

func solve_tower(job: CookingJob, layers: int, source: int, spare: int, destination: int) -> void:
	if layers == 0:
		return
	solve_tower(job,layers-1,source,destination,spare)
	check(job.transfer(source,destination),"Legal top-layer move at configured difficulty")
	solve_tower(job,layers-1,spare,source,destination)

func edge_cases() -> void:
	var harder := Job.new(Job.BURGER,3,4,2,2,4,0)
	solve_tower(harder,4,0,1,2)
	check(harder.finished,"Four-layer burger is solvable")
	var job := Job.new(Job.CHICKEN,3,4,2,2,3,0)
	for i in 3:
		job.coat()
		job.load_basket(i)
	check(job.lift(1)=="Undercooked" and job.lift(6)=="Golden" and job.lift(10)=="Burnt","Independent fry timers and early/golden/late outcomes")
	check(job.finished and not job.quality,"Imperfect chicken retains failed quality")
	var a := Session.take_order(91,Job.CHICKEN)
	var b := Session.take_order(92,Job.BURGER)
	b.left = 0.01
	await frames(4)
	check(Session.orders.size()==1 and Session.current()==a and b.status=="Expired","Upcoming expiry withdraws only its ticket")
	Session.begin(Job.CHICKEN)
	a.job = job
	await frames(3)
	Session.deliver(91)
	check(a.status=="Disappointed" and Session.hand.is_empty(),"Bad preparation resolves as disappointed")
	var c := Session.take_order(93,Job.PIZZA)
	Session.hand = {"order":c.id,"dish":"Burger","quality":true}
	Session.deliver(93)
	check(c.status=="Disappointed","Wrong dish fails verification")
	var d := Session.take_order(94,Job.BURGER)
	var e := Session.take_order(95,Job.PIZZA)
	Session.hand = {"order":d.id,"dish":"Burger","quality":true}
	d.left = 0.01
	await frames(4)
	check(Session.current()==e and Session.hand.is_empty(),"Expired carried order clears hand and advances queue")
	e.left=0.01
	await frames(4)
	check(Session.orders.is_empty(),"Queue reusable after timeouts")

func run() -> void:
	reparent(get_tree().root)
	screenshots = "--screenshots" in OS.get_cmdline_user_args()
	get_tree().change_scene_to_file("res://game/ui/Title.tscn")
	await get_tree().scene_changed
	var title = get_tree().current_scene
	display_checks = "--display-checks" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if display_checks:
		await display_modes(title)
	await snap("start")
	key(KEY_SPACE)
	await frames(15)
	check(title.on_menu and title.buttons.size()==5,"Any key reveals all five menu actions")
	await snap("menu")
	for index in [1,2,3]:
		if display_checks and index == 1:
			click_art(Vector2(495,210))
		else:
			title.buttons[index].pressed.emit()
		check(is_instance_valid(title.modal),"Menu dialog opens")
		if index == 1 and display_checks:
			var toggle = title.modal.find_children("*","Button",true,false).filter(func(b): return b.text.contains("F11")).front()
			toggle.pressed.emit()
			await frames(12)
			check(get_window().mode == Window.MODE_FULLSCREEN, "Options button uses the same fullscreen mode")
			key(KEY_F11)
			await frames(12)
			check(get_window().mode == Window.MODE_WINDOWED and title.modal != null, "F11 restores the window with Options still open")
		key(KEY_ESCAPE)
		await frames(2)
		check(title.modal==null,"Menu dialog closes")
	title.buttons[0].pressed.emit()
	await get_tree().scene_changed
	game = get_tree().current_scene
	game.diner.arrival_in = 999
	if "--touch-controls" in OS.get_cmdline_user_args():
		await frames(20)
		var start_x: float = game.chef.position.x
		touch(Vector2(133, 441), true)
		await frames(10)
		touch(Vector2(133, 441), false)
		check(game.chef.position.x > start_x + 15 and not Input.is_action_pressed("move_right"), "Touch arrow moves the chef and releases movement")
		await walk_to(Vector2(490, 475))
	await portal_and_furniture()
	game.diner.spawn_guest("Burger")
	await frames(75)
	game.diner.spawn_guest("Fried Chicken")
	await frames(75)
	game.diner.spawn_guest("Pizza")
	await frames(140)
	check(game.diner.line.size()==3,"Three independent arrivals queue")
	await snap("diner")
	await walk("move_up",30)
	check(game.chef.position.y>=454,"Cashier footprint blocks chef")
	for food in [Job.BURGER,Job.CHICKEN,Job.PIZZA]:
		await interact()
		check(Session.orders.snapshot().back().dish==food,"Cashier assigns intended customer")
		await frames(68)
	check(Session.orders.size()==3,"Three open FIFO orders")
	await walk_to(Vector2(492,480))
	await multiple_dishes()
	await interrupted_service()
	await edge_cases()
	print("Shift integration: %d checks, %d failed" % [checks,failures])
	Audio.stop()
	# Drain the real-time audio mixer during accelerated, fixed-FPS runs.
	var until := Time.get_ticks_msec()+180
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
