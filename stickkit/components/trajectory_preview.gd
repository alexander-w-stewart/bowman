@tool
class_name TrajectoryPreview
extends Line2D
## Draws the predicted flight path of a projectile. Points are in global space.

@export_range(4, 240) var steps := 60
@export var step_time := 1.0 / 30.0
## Show only this share of the path (lower = harder).
@export_range(0.05, 1.0, 0.05) var preview_fraction := 0.35


func _ready() -> void:
	top_level = true
	if not Engine.is_editor_hint():
		hide()


func show_path(origin: Vector2, velocity: Vector2, gravity: float, wind: Vector2 = Vector2.ZERO) -> void:
	var n := maxi(2, int(steps * preview_fraction))
	global_position = Vector2.ZERO
	global_rotation = 0.0
	points = Arrow.simulate(origin, velocity, gravity, wind, step_time, n)
	show()


func clear_path() -> void:
	hide()
