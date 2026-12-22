class_name Swarm
extends Node2D
## Angry bees from a fallen hive: a cloud that hurts any archer inside it a
## little at a time, then drifts off.

@export var radius := 120.0
@export var damage_per_second := 6.0
@export var lifetime := 7.0

var _age := 0.0
var _tick := 0.0
var _bees: Array[Vector2] = []


func _ready() -> void:
	z_index = 6
	for i in 18:
		_bees.append(Vector2.from_angle(randf() * TAU) * randf() * radius * 0.7)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += delta
	for i in _bees.size():
		_bees[i] += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 220.0 * delta
		if _bees[i].length() > radius * 0.8:
			_bees[i] *= 0.9
	if _tick >= 0.5:
		_tick = 0.0
		for n in get_tree().get_nodes_in_group(&"archers"):
			var a := n as Archer
			if a and not a.dead and a.aim_point().distance_to(global_position) < radius:
				a.health.damage(roundf(damage_per_second * 0.5), self)
	if _age > lifetime:
		modulate.a -= delta
		if modulate.a <= 0.0:
			queue_free()
	queue_redraw()


func _draw() -> void:
	for b in _bees:
		draw_circle(b, 4.0, Color(0.95, 0.8, 0.15))
		draw_line(b + Vector2(-3, 0), b + Vector2(3, 0), Color(0.08, 0.08, 0.1), 2.0)
		draw_line(b + Vector2(-2, -4), b + Vector2(2, -6), Color(1, 1, 1, 0.8), 2.0)
