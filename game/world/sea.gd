@tool
class_name Sea
extends Node2D
## Waves in front of the ships' hulls: a band of water from `level` down,
## with a rolling crest. Purely visual. Origin x = middle; y = water line.

@export var width := 9000.0
@export var depth := 1600.0
@export var water := Color(0.18, 0.42, 0.62, 0.95)
@export var foam := Color(0.85, 0.94, 0.98)

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	var x := -width * 0.5
	while x <= width * 0.5:
		pts.append(Vector2(x, sin(x * 0.012 + _t * 1.6) * 9.0 + sin(x * 0.031 - _t) * 4.0))
		x += 24.0
	var poly := pts.duplicate()
	poly.append(Vector2(width * 0.5, depth))
	poly.append(Vector2(-width * 0.5, depth))
	draw_colored_polygon(poly, water)
	draw_polyline(pts, foam, 5.0)
