@tool
class_name Scenery
extends Node2D
## Non-solid background art for outdoor levels: a big tree, a shop front, a
## saloon front, a castle tower or an ice fort wall. Origin = ground middle.
## Drawn behind archers and props; platforms and walls are added separately.

enum Look { TREE, SHOP, SALOON, CASTLE, FORT }

@export var look := Look.TREE:
	set(v):
		look = v
		queue_redraw()
@export var size := Vector2(300, 700):
	set(v):
		size = v
		queue_redraw()
@export var color := Color(0.7, 0.55, 0.4):
	set(v):
		color = v
		queue_redraw()
@export var sign_text := ""
## Saloon: leave out the painted half-doors (real SaloonDoors swing there).
@export var swing_doors := false
## Castle: which way the flag flies (1 = right, red; -1 = left, blue).
@export var flag_side := 1
@export var edge_color := Color(0.08, 0.08, 0.1)


## The upstairs windows of a shop or saloon, as global rects.
func window_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if look != Look.SHOP and look != Look.SALOON:
		return out
	for x in [-size.x * 0.25, size.x * 0.25]:
		out.append(Rect2(to_global(Vector2(x - 36, -size.y + 70)), Vector2(72, 90)))
	return out


func _draw() -> void:
	var w := size.x
	var h := size.y
	match look:
		Look.TREE:
			var trunk := PackedVector2Array([Vector2(-w * 0.22, 0), Vector2(-w * 0.12, -h * 0.85), Vector2(w * 0.12, -h * 0.85), Vector2(w * 0.22, 0)])
			draw_colored_polygon(trunk, Color(0.42, 0.28, 0.16))
			var t2 := trunk.duplicate()
			t2.append(trunk[0])
			draw_polyline(t2, edge_color, 5.0)
			for i in 9:
				var y := -h * (0.45 + 0.07 * (i % 4))
				var x := (i - 4) * w * 0.28
				draw_circle(Vector2(x, y - h * 0.4), w * 0.55, Color(0.22, 0.48, 0.24).lightened(0.04 * (i % 3)))
			for i in 6:
				var a := i / 6.0 * TAU
				draw_circle(Vector2(cos(a) * w * 0.6, -h * 0.95 + sin(a) * h * 0.12), w * 0.45, Color(0.28, 0.55, 0.28))
		Look.SHOP, Look.SALOON:
			var r := Rect2(-w * 0.5, -h, w, h)
			draw_rect(r, color)
			var y := -16.0
			while y > -h:
				draw_line(Vector2(-w * 0.5, y), Vector2(w * 0.5, y), color.darkened(0.12), 2.0)
				y -= 16.0
			if look == Look.SALOON:
				var top := Rect2(-w * 0.5, -h - 60, w, 60)
				draw_rect(top, color.darkened(0.08))
				draw_rect(top, edge_color, false, 4.0)
			# Windows upstairs, door downstairs.
			for x in [-w * 0.25, w * 0.25]:
				var win := Rect2(x - 36, -h + 70, 72, 90)
				draw_rect(win, Color(0.75, 0.86, 0.95))
				draw_line(win.get_center() - Vector2(0, 45), win.get_center() + Vector2(0, 45), edge_color, 3.0)
				draw_rect(win, edge_color, false, 4.0)
			var door := Rect2(-50, -170, 100, 170)
			draw_rect(door, color.darkened(0.45))
			if look == Look.SALOON and not swing_doors:
				for s in [-1.0, 1.0]:
					draw_rect(Rect2(s * 48.0 - (40.0 if s > 0 else 0.0), -130, 40, 70), color.lightened(0.15))
					draw_rect(Rect2(s * 48.0 - (40.0 if s > 0 else 0.0), -130, 40, 70), edge_color, false, 3.0)
			draw_rect(door, edge_color, false, 4.0)
			if sign_text != "":
				var sr := Rect2(-w * 0.35, -h - (48.0 if look == Look.SALOON else 0.0) - (0.0 if look == Look.SALOON else 40.0), w * 0.7, 40)
				draw_rect(sr, Color(0.95, 0.9, 0.75))
				draw_rect(sr, edge_color, false, 3.0)
				draw_string(ThemeDB.fallback_font, sr.position + Vector2(0, 30), sign_text, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 28, edge_color)
			draw_rect(r, edge_color, false, 5.0)
		Look.CASTLE, Look.FORT:
			var col := color
			var r := Rect2(-w * 0.5, -h, w, h)
			draw_rect(r, col)
			var row := 0
			var y := 0.0
			while y > -h:
				var off := 0.0 if row % 2 == 0 else 30.0
				var x := -w * 0.5 + off
				while x < w * 0.5:
					draw_line(Vector2(x, y), Vector2(x, y - 30), col.darkened(0.15), 2.0)
					x += 60.0
				draw_line(Vector2(-w * 0.5, y), Vector2(w * 0.5, y), col.darkened(0.15), 2.0)
				y -= 30.0
				row += 1
			if look == Look.CASTLE:
				for i in 3:
					var sl := Rect2(-12 + (i - 1) * w * 0.3, -h * (0.35 + 0.25 * (i % 2)), 24, 60)
					draw_rect(sl, Color(0.15, 0.15, 0.18))
				# A flag on the back corner.
				var fx := -w * 0.5 + 20.0 if flag_side > 0 else w * 0.5 - 20.0
				draw_line(Vector2(fx, -h), Vector2(fx, -h - 150), edge_color, 4.0)
				draw_colored_polygon(PackedVector2Array([Vector2(fx, -h - 150), Vector2(fx + 60 * flag_side, -h - 130), Vector2(fx, -h - 110)]), Color(0.8, 0.2, 0.2) if flag_side > 0 else Color(0.2, 0.4, 0.85))
			draw_rect(r, edge_color if look == Look.CASTLE else Color(0.3, 0.5, 0.7), false, 5.0)
