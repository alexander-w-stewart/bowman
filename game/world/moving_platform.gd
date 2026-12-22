class_name MovingPlatform
extends AnimatableBody2D
## Base for things that move by themselves and carry what stands on them (a
## swinging trapeze, a ship on the waves). Override _pose(t) -> Transform2D
## (relative to the start transform). Archers on it ask carry_velocity().

var _time := 0.0
var _home := Transform2D.IDENTITY
var _prev := Transform2D.IDENTITY


func _ready() -> void:
	sync_to_physics = true
	_home = transform
	_prev = global_transform


func _physics_process(delta: float) -> void:
	_prev = global_transform
	_time += delta
	transform = _home * _pose(_time)


## Override: offset from the start, at time t.
func _pose(_t: float) -> Transform2D:
	return Transform2D.IDENTITY


## Velocity (px/s) of the platform at global `point`, for riders.
func carry_velocity(point: Vector2) -> Vector2:
	var dt := get_physics_process_delta_time()
	var local := _prev.affine_inverse() * point
	return (global_transform * local - point) / dt
