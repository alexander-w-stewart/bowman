@tool
class_name WindIndicator
extends Control
## Shows wind strength and direction as an arrow.

@export var wind := 0.0:
	set(v):
		wind = v
		queue_redraw()
## Wind value drawn at full length.
@export var max_wind := 160.0
@export var color := Color(0.08, 0.08, 0.1)


func _draw() -> void:
	var c := size * 0.5
	var font := get_theme_default_font()
	var txt := "Wind  calm" if absf(wind) < 1.0 else "Wind  %d" % roundi(absf(wind) / max_wind * 10.0)
	draw_string(font, Vector2(0, 30), txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, color)
	if absf(wind) < 1.0:
		return
	var half := clampf(absf(wind) / max_wind, 0.1, 1.0) * size.x * 0.45
	var s := signf(wind)
	var a := Vector2(c.x - half * s, c.y + 18)
	var b := Vector2(c.x + half * s, c.y + 18)
	StickStroke.segment(self, a, b, 6.0, color)
	draw_colored_polygon(PackedVector2Array([b + Vector2(14 * s, 0), b + Vector2(-6 * s, -12), b + Vector2(-6 * s, 12)]), color)
