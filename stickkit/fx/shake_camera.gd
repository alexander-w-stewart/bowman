class_name ShakeCamera
extends Camera2D
## A Camera2D with trauma-based screen shake and smooth follow/focus helpers.

@export var max_offset := Vector2(28, 20)
@export var max_roll := 0.03
## Trauma lost per second.
@export var decay := 1.6
## How fast the camera moves toward its target (0 = instant).
@export var follow_speed := 5.0

## Follow this node if set; otherwise move toward `focus_point`.
var follow: Node2D
var focus_point := Vector2.ZERO
var focus_zoom := Vector2.ONE
var _trauma := 0.0
var _noise := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	add_to_group(&"shake_camera")
	focus_point = global_position
	focus_zoom = zoom
	_noise.frequency = 2.0


## Adds shake (0..1). Shake strength is trauma squared.
func shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func focus_on(point: Vector2, new_zoom: Vector2 = zoom) -> void:
	follow = null
	focus_point = point
	focus_zoom = new_zoom


## Snaps to the current target without smoothing.
func snap() -> void:
	global_position = follow.global_position if is_instance_valid(follow) else focus_point
	zoom = focus_zoom


func _process(delta: float) -> void:
	_t += delta
	var target := focus_point
	if is_instance_valid(follow):
		target = follow.global_position
	elif follow != null:
		follow = null
	var k := 1.0 if follow_speed <= 0.0 else 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(target, k)
	zoom = zoom.lerp(focus_zoom, k)
	_trauma = maxf(_trauma - decay * delta, 0.0)
	var s := _trauma * _trauma
	offset = Vector2(_noise.get_noise_2d(_t * 40.0, 0.0), _noise.get_noise_2d(0.0, _t * 40.0)) * max_offset * s
	rotation = _noise.get_noise_2d(_t * 40.0, 100.0) * max_roll * s
