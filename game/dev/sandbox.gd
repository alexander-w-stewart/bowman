extends Node2D
## Test bench for the kit: one archer you control and a dummy target.
## Press R to reset the target, T to make the target shoot back (AI).

@onready var player: Archer = $Player
@onready var dummy: Archer = $Dummy


func _ready() -> void:
	player.set_active(true)
	dummy.set_active(true)
	player.arrow_finished.connect(func(a: Arrow) -> void:
		if is_instance_valid(a):
			print("arrow finished at ", a.global_position, " hit ", a.hit_target))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_R:
				get_tree().reload_current_scene()
			KEY_T:
				dummy.ai_take_shot(player.aim_point())
