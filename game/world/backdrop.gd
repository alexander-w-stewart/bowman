@tool
class_name Backdrop
extends Node2D
## A sky gradient with a sun, clouds and two layers of distant hills, all drawn in code.

@export var size := Vector2(1920, 1080):
	set(v):
		size = v
		queue_redraw()
@export var sky_top := Color(0.38, 0.62, 0.88):
	set(v):
		sky_top = v
		queue_redraw()
@export var sky_bottom := Color(0.86, 0.92, 0.96):
	set(v):
		sky_bottom = v
		queue_redraw()
@export var far_hills := Color(0.62, 0.74, 0.78):
	set(v):
		far_hills = v
		queue_redraw()
@export var near_hills := Color(0.5, 0.66, 0.6):
	set(v):
		near_hills = v
		queue_redraw()
@export var sun_position := Vector2(1500, 200):
	set(v):
		sun_position = v
		queue_redraw()
@export var seed_value := 7:
	set(v):
		seed_value = v
		queue_redraw()
## Clouds drift this many pixels per second.
@export var cloud_speed := 12.0

var _t := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	draw_circle(sun_position, 70, Color(1, 0.95, 0.75, 0.35), true, -1.0, true)
	draw_circle(sun_position, 52, Color(1, 0.93, 0.6), true, -1.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 5:
		var cx := fposmod(rng.randf_range(0, size.x) + _t * cloud_speed * rng.randf_range(0.6, 1.4), size.x + 400) - 200
		var cy := rng.randf_range(80, size.y * 0.35)
		var s := rng.randf_range(0.7, 1.3)
		for j in 4:
			draw_circle(Vector2(cx + (j - 1.5) * 38 * s, cy - (12 if j % 3 else 0) * s), (34 - absf(j - 1.5) * 6) * s, Color(1, 1, 1, 0.85), true, -1.0, true)
	_hills(rng, size.y * 0.62, 90.0, far_hills)
	_hills(rng, size.y * 0.74, 70.0, near_hills)


func _hills(rng: RandomNumberGenerator, base: float, amp: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var f1 := rng.randf_range(0.002, 0.004)
	var f2 := rng.randf_range(0.006, 0.01)
	var ph := rng.randf() * TAU
	var x := 0.0
	while x <= size.x + 40.0:
		pts.append(Vector2(x, base - amp * (0.6 * sin(x * f1 + ph) + 0.4 * sin(x * f2 + ph * 2.0))))
		x += 40.0
	pts.append(Vector2(size.x + 40, size.y))
	pts.append(Vector2(0, size.y))
	draw_colored_polygon(pts, color)
