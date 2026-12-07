class_name DinerPerson
extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $Sprite

func animate(displacement: Vector2) -> void:
	if displacement.is_zero_approx():
		sprite.play("idle")
	elif absf(displacement.x) > absf(displacement.y):
		sprite.play("walk_left" if displacement.x < 0 else "walk_right")
	else:
		sprite.play("walk_up" if displacement.y < 0 else "walk_down")
