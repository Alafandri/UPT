extends CanvasLayer

@export var heart_scene : PackedScene

var max_hp = 5
var current_hp = 3

func _ready() -> void:
	setup_hp()

func setup_hp():
	validate_hp()
	clean_current_representation()
	draw_hearts()

# healing
func heal(healamount):
	current_hp += healamount
	setup_hp()

# take damage
func hit(hitamount):
	current_hp -= hitamount
	setup_hp()

# getting how much hp current char has
func validate_hp():
	current_hp = [current_hp, max_hp].min()
	if current_hp <= 0:
		get_parent().die()
	
	var vignette_material = $"../Vignette/ColorRect".material as ShaderMaterial
	if vignette_material:
		if current_hp == 1:
			vignette_material.set_shader_parameter("color", Color("0a0000ff"))
		else:
			vignette_material.set_shader_parameter("color", Color("000000"))

func clean_current_representation():
	for child in $HBoxContainer.get_children():
		child.queue_free()

# This updates the heart icons
func draw_hearts():
	for x in current_hp:
		var heart_instance = heart_scene.instantiate()
		$HBoxContainer.add_child(heart_instance)
