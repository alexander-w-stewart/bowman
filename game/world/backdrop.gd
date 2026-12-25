@tool
class_name Backdrop
extends Node2D
## A sky gradient with a sun, clouds and two layers of distant hills, all drawn in code.
## Laid out for `size`, and carried on past it to fill wider or taller screens.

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
## The sun wears sunglasses (it was shot three times).
@export var sunglasses := false:
	set(v):
		sunglasses = v
		queue_redraw()
## Night in space: stars and the Earth instead of the sun and clouds.
@export var night := false:
	set(v):
		night = v
		queue_redraw()

var _t := 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	queue_redraw()


## What the screen shows, in local coordinates, always at least `size`.
func _view() -> Rect2:
	var r := Rect2(Vector2.ZERO, size)
	if Engine.is_editor_hint():
		return r
	return r.merge(get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()).grow(40.0)


## The x offsets that repeat something every `period` pixels across the view.
func _repeats(view: Rect2, period: float) -> Array:
	return range(floori(view.position.x / period), ceili(view.end.x / period)).map(
		func(i: int) -> float: return i * period)


func _draw() -> void:
	var view := _view()
	draw_rect(Rect2(view.position, Vector2(view.size.x, -view.position.y)), sky_top)
	draw_rect(Rect2(view.position.x, size.y, view.size.x, view.end.y - size.y), sky_bottom)
	draw_polygon(PackedVector2Array([Vector2(view.position.x, 0), Vector2(view.end.x, 0), Vector2(view.end.x, size.y), Vector2(view.position.x, size.y)]),
		PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if night:
		for i in 140:
			var p := Vector2(rng.randf() * size.x, rng.randf() * size.y * 0.7)
			var tw := 0.6 + 0.4 * sin(_t * rng.randf_range(1.0, 3.0) + i)
			var star := rng.randf_range(1.0, 2.6)
			for dx: float in _repeats(view, size.x):
				draw_circle(p + Vector2(dx, 0), star, Color(1, 1, 1, tw))
		# The Earth, where the sun would be.
		draw_circle(sun_position, 64, Color(0.25, 0.45, 0.85), true, -1.0, true)
		for k in 5:
			draw_circle(sun_position + Vector2(rng.randf_range(-35, 35), rng.randf_range(-35, 35)), rng.randf_range(10, 22), Color(0.3, 0.65, 0.35), true, -1.0, true)
		draw_arc(sun_position, 64, 0, TAU, 48, Color(0.7, 0.85, 1.0, 0.5), 6.0, true)
		_hills(rng, size.y * 0.66, 60.0, far_hills)
		_hills(rng, size.y * 0.76, 40.0, near_hills)
		return
	draw_circle(sun_position, 70, Color(1, 0.95, 0.75, 0.35), true, -1.0, true)
	draw_circle(sun_position, 52, Color(1, 0.93, 0.6), true, -1.0, true)
	if sunglasses:
		for s in [-1.0, 1.0]:
			draw_circle(sun_position + Vector2(s * 20, -6), 16, Color(0.08, 0.08, 0.1), true, -1.0, true)
			draw_line(sun_position + Vector2(s * 36, -10), sun_position + Vector2(s * 50, -18), Color(0.08, 0.08, 0.1), 4.0)
		draw_line(sun_position + Vector2(-6, -8), sun_position + Vector2(6, -8), Color(0.08, 0.08, 0.1), 4.0)
		draw_arc(sun_position + Vector2(0, 12), 16, 0.4, PI - 0.4, 12, Color(0.45, 0.3, 0.1), 3.0, true)
	for i in 5:
		var cx := fposmod(rng.randf_range(0, size.x) + _t * cloud_speed * rng.randf_range(0.6, 1.4), size.x + 400) - 200
		var cy := rng.randf_range(80, size.y * 0.35)
		var s := rng.randf_range(0.7, 1.3)
		for dx: float in _repeats(view.grow(200.0), size.x + 400.0):
			for j in 4:
				draw_circle(Vector2(cx + dx + (j - 1.5) * 38 * s, cy - (12 if j % 3 else 0) * s), (34 - absf(j - 1.5) * 6) * s, Color(1, 1, 1, 0.85), true, -1.0, true)
	_hills(rng, size.y * 0.62, 90.0, far_hills)
	_hills(rng, size.y * 0.74, 70.0, near_hills)


func _hills(rng: RandomNumberGenerator, base: float, amp: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var f1 := rng.randf_range(0.002, 0.004)
	var f2 := rng.randf_range(0.006, 0.01)
	var ph := rng.randf() * TAU
	var view := _view()
	var x := floorf(view.position.x / 40.0) * 40.0
	var left := x
	while x <= view.end.x + 40.0:
		pts.append(Vector2(x, base - amp * (0.6 * sin(x * f1 + ph) + 0.4 * sin(x * f2 + ph * 2.0))))
		x += 40.0
	pts.append(Vector2(x - 40.0, view.end.y))
	pts.append(Vector2(left, view.end.y))
	draw_colored_polygon(pts, color)
