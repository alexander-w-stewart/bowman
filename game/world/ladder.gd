@tool
class_name Ladder
extends Node2D
## A wooden ladder. Origin = bottom middle (on the floor); it reaches `height`
## up. Archers grab it with up (and from the top with down): it is in the
## "ladders" group and gives ladder_rect(), which is all Archer needs.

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


func _draw() -> void:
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
