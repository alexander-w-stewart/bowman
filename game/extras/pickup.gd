class_name Pickup
extends Node2D
## Something lying on the floor to pick up by walking over it: a golden arrow
## or a lost headband. Falls to the floor first. `picked(by)` then it goes.

signal picked(by: Archer)

enum Kind { GOLDEN_ARROW, HEADBAND }

@export var kind := Kind.GOLDEN_ARROW
@export var color := Color(0.95, 0.75, 0.15)

var velocity := Vector2.ZERO
var _resting := false
var _age := 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if not _resting:
		velocity.y += 1400.0 * delta
		var to := global_position + velocity * delta
		var q := PhysicsRayQueryParameters2D.create(global_position, to + Vector2(0, 6), 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and velocity.y > 0.0:
			global_position = (hit.position as Vector2) - Vector2(0, 6)
			_resting = true
		else:
			global_position = to
		if global_position.y > 4000.0:
			queue_free()
		return
	# Something under us went away (a box broke): fall again.
	var below := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 14), 1)
	if get_world_2d().direct_space_state.intersect_ray(below).is_empty():
		_resting = false
		velocity = Vector2.ZERO
		return
	if _age < 0.5:
		return
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a and not a.dead and Faller.archer_box(a).grow(14.0).has_point(global_position):
			picked.emit(a)
			queue_free()
			return


func _draw() -> void:
	var bob := sin(_age * 4.0) * 3.0 if _resting else 0.0
	match kind:
		Kind.GOLDEN_ARROW:
			var glow := 0.25 + 0.15 * sin(_age * 6.0)
			draw_circle(Vector2(0, -8 + bob), 26.0, Color(1.0, 0.85, 0.3, glow))
			draw_set_transform(Vector2(-30, -8 + bob), -0.15)
			StickStroke.arrow(self, Vector2(60, 0), Vector2.RIGHT, 60.0, 4.0, Color(0.95, 0.75, 0.15), Color(1.0, 0.9, 0.4), Color(1.0, 0.85, 0.2))
			draw_set_transform(Vector2.ZERO)
		Kind.HEADBAND:
			draw_arc(Vector2(0, -6 + bob), 11.0, 0.0, TAU, 20, color, 5.0, true)
			StickStroke.segment(self, Vector2(10, -4 + bob), Vector2(22, 2 + bob), 4.0, color)
