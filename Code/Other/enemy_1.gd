extends CharacterBody2D

@onready var damageArea: Area2D = $DamageArea

var maxHp = 3
var currentHp = maxHp

func _ready() -> void:
	add_to_group("enemy")

func _physics_process(_delta: float) -> void:
	for body in damageArea.get_overlapping_bodies():
		if body.is_in_group("player"):
			body.hit()
			var knockbackDirection = (body.global_position - global_position).normalized()
			body.applyKnockback(knockbackDirection, 450.0, 0.12)

# take damage
func hit(hitamount):
	currentHp -= hitamount
	modulate = Color(10, 10, 10) # flash
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	if currentHp <= 0:
		await tween.finished
		die()

func die() -> void:
	queue_free()
