class_name HitSpark
extends CPUParticles2D
## A one-shot burst of particles that frees itself. Drop one in a scene to tune
## it in the editor, or call HitSpark.spawn() from code.


static func spawn(parent: Node, at: Vector2, color: Color = Color(0.9, 0.15, 0.1), amount_: int = 14) -> HitSpark:
	var p := HitSpark.new()
	p.amount = amount_
	p.color = color
	parent.add_child(p)
	p.global_position = at
	p.restart()
	return p


func _init() -> void:
	one_shot = true
	explosiveness = 0.95
	lifetime = 0.6
	amount = 14
	direction = Vector2.UP
	spread = 180.0
	gravity = Vector2(0, 900)
	initial_velocity_min = 120.0
	initial_velocity_max = 320.0
	scale_amount_min = 3.0
	scale_amount_max = 6.0
	z_index = 40


func _ready() -> void:
	emitting = true
	finished.connect(queue_free)
