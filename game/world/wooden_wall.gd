@tool
class_name WoodenWall
extends StaticBody2D
## A tall wall of vertical planks held by two cross beams, with pointed tops.
## Solid on layer 1: arrows stick in it. Origin = bottom middle; the bottom
## `sink` pixels go into the ground so it sits on uneven ground.

@export var size := Vector2(48, 340):
	set(v):
		size = v
		_rebuild()
@export var sink := 30.0:
	set(v):
		sink = v
		_rebuild()
@export var plank_width := 16.0:
	set(v):
		plank_width = v
		queue_redraw()
@export var wood_color := Color(0.66, 0.46, 0.26)
@export var dark_wood_color := Color(0.5, 0.33, 0.18)
@export var edge_color := Color(0.08, 0.08, 0.1)

var _shape: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x, size.y + sink)
	_shape.shape = rect
	_shape.position = Vector2(0, (sink - size.y) * 0.5)


func _draw() -> void:
	var left := -size.x * 0.5
	var n := maxi(1, int(round(size.x / plank_width)))
	var pw := size.x / n
	for i in n:
		var x := left + i * pw
		var tip := -size.y - pw * 0.6
		var plank := PackedVector2Array([Vector2(x, sink), Vector2(x, -size.y),
			Vector2(x + pw * 0.5, tip), Vector2(x + pw, -size.y), Vector2(x + pw, sink)])
		draw_colored_polygon(plank, wood_color if i % 2 == 0 else wood_color.darkened(0.08))
		var outline := plank.duplicate()
		outline.append(plank[0])
		draw_polyline(outline, edge_color, 3.0, true)
	for y in [-size.y * 0.25, -size.y * 0.75]:
		var beam := Rect2(left - 6, y - 10, size.x + 12, 20)
		draw_rect(beam, dark_wood_color)
		draw_rect(beam, edge_color, false, 3.0)
		for x in [left + 2, left + size.x - 8]:
			draw_circle(Vector2(x + 3, y), 3.0, edge_color)
