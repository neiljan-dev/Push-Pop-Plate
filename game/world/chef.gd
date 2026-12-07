extends "res://game/world/person.gd"

@export var speed := 187.0
var controls_enabled := true

func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	if controls_enabled:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	var step := get_position_delta()
	# Collision recovery can nudge a stationary body away from a counter.
	animate(step if direction.dot(step) > 0.01 else Vector2.ZERO)
