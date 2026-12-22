class_name MoonProps
extends Node2D
## Scenery on the Moon: a lander on its legs and a flag. Not solid.
## Origin y = the floor line.

var lander_x := 0.0
var flag_x := 0.0


func _draw() -> void:
	var edge := Color(0.08, 0.08, 0.1)
	var gold := Color(0.85, 0.7, 0.3)
	var lx := lander_x
	for s in [-1.0, 1.0]:
		draw_line(Vector2(lx + s * 40, -110), Vector2(lx + s * 90, 0), edge, 5.0)
		draw_line(Vector2(lx + s * 82, 0), Vector2(lx + s * 100, 0), edge, 6.0)
	draw_rect(Rect2(lx - 60, -150, 120, 60), gold)
	draw_rect(Rect2(lx - 60, -150, 120, 60), edge, false, 4.0)
	var top := PackedVector2Array([Vector2(lx - 45, -150), Vector2(lx + 45, -150), Vector2(lx + 30, -220), Vector2(lx - 30, -220)])
	draw_colored_polygon(top, Color(0.8, 0.8, 0.82))
	top.append(top[0])
	draw_polyline(top, edge, 4.0)
	draw_circle(Vector2(lx, -185), 14.0, Color(0.2, 0.25, 0.35))
	draw_circle(Vector2(lx, -185), 14.0, edge, false, 3.0)
	var fx := flag_x
	draw_line(Vector2(fx, 0), Vector2(fx, -190), Color(0.85, 0.85, 0.88), 5.0)
	# Bowman's flag: an arrow on red.
	var cloth := Rect2(fx, -190, 90, 56)
	draw_rect(cloth, Color(0.85, 0.2, 0.2))
	draw_line(Vector2(fx + 14, -162), Vector2(fx + 74, -162), Color(1, 1, 1), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(fx + 80, -162), Vector2(fx + 66, -171), Vector2(fx + 66, -153)]), Color(1, 1, 1))
	draw_line(Vector2(fx + 14, -162), Vector2(fx + 8, -170), Color(1, 1, 1), 3.0)
	draw_line(Vector2(fx + 14, -162), Vector2(fx + 8, -154), Color(1, 1, 1), 3.0)
	draw_rect(cloth, edge, false, 3.0)
