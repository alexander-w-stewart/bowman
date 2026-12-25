class_name BirdSpawner
extends Node
## Spawns birds from the left and right screen edges, faster over time.

signal bird_spawned(bird: Bird)

@export var bird_scenes: Array[PackedScene] = []
## Relative chance of each scene in bird_scenes (missing = 1).
@export var weights: PackedFloat32Array = PackedFloat32Array()
## Where birds are added (empty = this node's parent).
@export var container: Node
@export var active := true
@export var interval_start := 1.8
@export var interval_end := 0.55
## Seconds to ramp from interval_start to interval_end.
@export var ramp_time := 80.0
@export var sky_top := 110.0
@export var sky_bottom := 600.0

var elapsed := 0.0
var _next := 0.6


func _process(delta: float) -> void:
	if not active or bird_scenes.is_empty():
		return
	elapsed += delta
	_next -= delta
	if _next <= 0.0:
		spawn()
		var k := clampf(elapsed / ramp_time, 0.0, 1.0)
		_next = lerpf(interval_start, interval_end, k) * randf_range(0.7, 1.3)


func spawn() -> Bird:
	var bird := _pick().instantiate() as Bird
	var from_left := randf() < 0.5
	# The part of the world on screen (more than 1920 wide on a wide monitor).
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	bird.position = Vector2(view.position.x - 60.0 if from_left else view.end.x + 60.0, randf_range(sky_top, sky_bottom))
	bird.direction = 1 if from_left else -1
	(container if container else get_parent()).add_child(bird)
	bird_spawned.emit(bird)
	return bird


func _pick() -> PackedScene:
	var total := 0.0
	for i in bird_scenes.size():
		total += weights[i] if i < weights.size() else 1.0
	var r := randf() * total
	for i in bird_scenes.size():
		r -= weights[i] if i < weights.size() else 1.0
		if r <= 0.0:
			return bird_scenes[i]
	return bird_scenes[0]
