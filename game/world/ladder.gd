@tool
class_name Ladder
extends Node2D
## A wooden ladder. Origin = bottom middle (on the floor); it reaches `height`
## up. Archers grab it with up (and from the top with down): it is in the
## "ladders" group and gives ladder_rect(), which is all Archer needs.

enum Look { WOOD, ROPE, ICE, LIBRARY }

@export var look := Look.WOOD:
	set(v):
		look = v
		queue_redraw()
## A library ladder rolls along a rail: while climbing, left/right pushes it
## between these global x limits (both 0 = fixed).
@export var rail_min_x := 0.0
@export var rail_max_x := 0.0
@export var roll_speed := 240.0
@export var height := 260.0:
	set(v):
		height = v
		queue_redraw()
@export var width := 40.0:
	set(v):
		width = v
		queue_redraw()
@export var rung_spacing := 32.0
@export var wood_color := Color(0.6, 0.42, 0.24)
@export var edge_color := Color(0.08, 0.08, 0.1)


func _ready() -> void:
	add_to_group(&"ladders")


## The climbable area in global coordinates: top = where you step off,
## bottom = the floor.
func ladder_rect() -> Rect2:
	var sc := global_scale
	return Rect2(global_position + Vector2(-width * 0.5 * sc.x, -height * sc.y), Vector2(width * sc.x, height * sc.y))


## True if it rolls on a rail.
func can_slide() -> bool:
	return rail_max_x > rail_min_x


## Rolls along the rail by `dx` (global px), within its limits.
func slide(dx: float) -> void:
	if not can_slide():
		return
	global_position.x = clampf(global_position.x + dx, rail_min_x, rail_max_x)
	queue_redraw()


func _draw() -> void:
	if look == Look.ROPE:
		var top := -height - 16.0
		for x in [-width * 0.5, width * 0.5]:
			draw_line(Vector2(x, 0), Vector2(x * 0.8, top), Color(0.45, 0.35, 0.22), 4.0)
		var yy := -rung_spacing * 0.6
		while yy > top + 8.0:
			draw_line(Vector2(-width * 0.45, yy), Vector2(width * 0.45, yy), Color(0.55, 0.42, 0.25), 4.0)
			yy -= rung_spacing
		return
	if look == Look.ICE:
		wood_color = Color(0.75, 0.9, 1.0)
	elif look == Look.LIBRARY:
		wood_color = Color(0.45, 0.25, 0.14)
		if can_slide():
			draw_circle(Vector2(-width * 0.5, -height - 20.0), 7.0, Color(0.7, 0.6, 0.3))
			draw_circle(Vector2(width * 0.5, -height - 20.0), 7.0, Color(0.7, 0.6, 0.3))
			draw_circle(Vector2(-width * 0.5, -4.0), 5.0, Color(0.2, 0.2, 0.2))
			draw_circle(Vector2(width * 0.5, -4.0), 5.0, Color(0.2, 0.2, 0.2))
	var top := -height - 24.0  # rails poke above the top to hold on to
	var x0 := -width * 0.5
	var x1 := width * 0.5
	var y := -rung_spacing * 0.6
	while y > top + 8.0:
		draw_line(Vector2(x0, y), Vector2(x1, y), edge_color, 8.0)
		draw_line(Vector2(x0, y), Vector2(x1, y), wood_color.darkened(0.1), 4.0)
		y -= rung_spacing
	for x in [x0, x1]:
		draw_line(Vector2(x, 0), Vector2(x, top), edge_color, 10.0)
		draw_line(Vector2(x, 0), Vector2(x, top), wood_color, 6.0)
