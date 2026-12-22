extends Node2D
## Gallery of the kit's pieces at a large scale: an archer that keeps shooting,
## a bare StickFigure cycling through its animations, and the bird variants.

@onready var archer: Archer = $Archer
@onready var figure: StickFigure = $Figure
@onready var label: Label = $AnimLabel

var _anims := [&"idle", &"hit", &"celebrate", &"die"]


func _ready() -> void:
	archer.set_active(true)
	for b in $Birds.get_children():
		(b as Bird).speed = 0.0
	_cycle()
	_shoot()


func _cycle() -> void:
	var i := 0
	while is_inside_tree():
		var a: StringName = _anims[i % _anims.size()]
		label.text = String(a)
		figure.play(&"RESET", 0.0)
		figure.play(a)
		await get_tree().create_timer(2.0).timeout
		i += 1


func _shoot() -> void:
	while is_inside_tree():
		await get_tree().create_timer(2.5).timeout
		archer.ai_take_shot(Vector2(randf_range(1300, 1800), randf_range(150, 400)))
