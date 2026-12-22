@tool
class_name Interior
extends Warehouse
## An indoor level's room, built like Warehouse (solid end walls, ceiling and
## roof; the floor is the level's Ground) but dressed as a mine, a library or
## a circus tent. Origin = floor at the middle.

enum Look { MINE, LIBRARY, TENT }

@export var look := Look.MINE:
	set(v):
		look = v
		_rebuild()


func _draw() -> void:
	var h := _half()
	var back := Rect2(-h, -height, width, height)
	match look:
		Look.MINE:
			draw_rect(back, Color(0.3, 0.25, 0.21))
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			for i in int(width / 18.0):
				var p := Vector2(rng.randf_range(-h, h), rng.randf_range(-height, 0))
				draw_circle(p, rng.randf_range(10, 34), Color(0.26, 0.21, 0.18))
			for i in int(width / 120.0):
				var p := Vector2(rng.randf_range(-h, h), rng.randf_range(-height, -40))
				draw_circle(p, 4.0, Color(0.95, 0.8, 0.25))  # gold flecks
			# Timber frames.
			var x := -h + 200.0
			while x < h - 100.0:
				draw_rect(Rect2(x - 12, -height, 24, height), Color(0.42, 0.28, 0.16))
				draw_rect(Rect2(x - 12, -height, 24, height), edge_color, false, 3.0)
				draw_circle(Vector2(x + 30, -height + 120), 12.0, Color(1.0, 0.8, 0.4, 0.9))
				draw_circle(Vector2(x + 30, -height + 120), 50.0, Color(1.0, 0.8, 0.4, 0.12))
				x += 380.0
		Look.LIBRARY:
			draw_rect(back, Color(0.42, 0.22, 0.24))
			var x := -h + 30.0
			while x < h:
				draw_line(Vector2(x, -height), Vector2(x, 0), Color(0.48, 0.27, 0.28), 10.0)
				x += 60.0
			draw_rect(Rect2(-h, -120, width, 120), Color(0.3, 0.17, 0.1))
			# Tall arched windows with moonlight.
			x = -h + 300.0
			while x < h - 200.0:
				var w := Rect2(x - 50, -height + 90, 100, 260)
				draw_rect(w, Color(0.25, 0.3, 0.5))
				draw_circle(Vector2(x, -height + 90), 50.0, Color(0.25, 0.3, 0.5))
				draw_circle(Vector2(x + 18, -height + 140), 16.0, Color(0.95, 0.95, 0.85))
				draw_line(Vector2(x, -height + 40), Vector2(x, -height + 350), edge_color, 4.0)
				draw_rect(w, edge_color, false, 4.0)
				x += 520.0
		Look.TENT:
			var n := int(width / 90.0) + 1
			for i in n:
				var r := Rect2(-h + i * 90.0, -height, 90.0, height)
				draw_rect(r, Color(0.8, 0.22, 0.22) if i % 2 == 0 else Color(0.96, 0.92, 0.82))
			draw_rect(back, Color(0, 0, 0, 0.18))
			# Spotlights.
			for x in [-h * 0.5, 0.0, h * 0.5]:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 20, -height), Vector2(x + 20, -height), Vector2(x + 160, 0), Vector2(x - 160, 0)]), Color(1, 1, 0.8, 0.13))
			# Ring.
			draw_rect(Rect2(-260, -30, 520, 30), Color(0.85, 0.2, 0.2))
			draw_rect(Rect2(-260, -30, 520, 30), edge_color, false, 3.0)


func _draw_front() -> void:
	var c := _front
	var walls := _solid_rects()
	var wall_col := Color(0.32, 0.27, 0.23)
	var ceil_col := Color(0.3, 0.25, 0.2)
	match look:
		Look.LIBRARY:
			wall_col = Color(0.36, 0.2, 0.12)
			ceil_col = Color(0.32, 0.18, 0.1)
		Look.TENT:
			wall_col = Color(0.85, 0.2, 0.2)
			ceil_col = Color(0.96, 0.92, 0.82)
	for r: Rect2 in walls:
		c.draw_rect(r, wall_col if r != walls[2] else ceil_col)
		c.draw_rect(r, edge_color, false, edge_width * 0.7)
	var roof := _roof_polygon()
	if look == Look.MINE:
		# Rock above: a lumpy mass instead of a roof.
		var rock := Rect2(roof[0].x, roof[1].y - 60.0, roof[3].x - roof[0].x, roof[0].y - roof[1].y + 60.0)
		c.draw_rect(rock, Color(0.36, 0.3, 0.25))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 30:
			c.draw_circle(Vector2(rng.randf_range(rock.position.x, rock.end.x), rng.randf_range(rock.position.y, rock.end.y)), rng.randf_range(20, 50), Color(0.31, 0.26, 0.22))
		c.draw_rect(rock, edge_color, false, 4.0)
	else:
		var col := Color(0.3, 0.18, 0.12) if look == Look.LIBRARY else Color(0.85, 0.2, 0.2)
		c.draw_colored_polygon(roof, col)
		if look == Look.TENT:
			var mid := (roof[1] + roof[2]) * 0.5
			c.draw_line(mid, mid + Vector2(0, -80), edge_color, 6.0)
			c.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -80), mid + Vector2(50, -68), mid + Vector2(0, -56)]), Color(0.95, 0.8, 0.2))
		var closed := roof.duplicate()
		closed.append(roof[0])
		c.draw_polyline(closed, edge_color, edge_width, true)
	c.draw_line(Vector2(-_half(), 0), Vector2(_half(), 0), edge_color, edge_width)
