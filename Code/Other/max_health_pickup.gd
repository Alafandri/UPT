extends Area2D

# heals player when food item picked up
func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.foodPickup()
		queue_free()
