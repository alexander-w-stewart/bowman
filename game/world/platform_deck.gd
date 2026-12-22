@tool
class_name PlatformDeck
extends StaticBody2D
## A raised wooden walkway on posts: a solid deck (layer 1, so archers stand
## on it, boxes rest on it and arrows stick in it) with a rail along the back.
## Origin = top middle of the deck; posts go down `post_length` to the floor.

@export var width := 420.0:
	set(v):
		width = v
		_rebuild()
@export var thickness := 22.0:
	set(v):
		thickness = v
		_rebuild()
@export var post_length := 260.0:
	set(v):
		post_length = v
		queue_redraw()
@export var wood_color := Color(0.62, 0.44, 0.25)
@export var dark_wood_color := Color(0.45, 0.3, 0.17)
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
	rect.size = Vector2(width, thickness)
	_shape.shape = rect
	_shape.position = Vector2(0, thickness * 0.5)


func _draw() -> void:
	var l := -width * 0.5
	# Posts and cross braces (behind, so a bit darker).
	var posts := [l + 14.0, 0.0, -l - 14.0]
	for x: float in posts:
		var r := Rect2(x - 8.0, thickness, 16.0, post_length - thickness)
		draw_rect(r, dark_wood_color)
		draw_rect(r, edge_color, false, 3.0)
	for i in posts.size() - 1:
		var a: float = posts[i]
		var b: float = posts[i + 1]
		draw_line(Vector2(a, thickness + 10.0), Vector2(b, thickness + 90.0), edge_color, 7.0)
		draw_line(Vector2(a, thickness + 10.0), Vector2(b, thickness + 90.0), dark_wood_color, 3.0)
	# Back rail.
	for x: float in posts:
		draw_line(Vector2(x, 0), Vector2(x, -70.0), edge_color, 6.0)
	draw_line(Vector2(l, -70.0), Vector2(-l, -70.0), edge_color, 8.0)
	draw_line(Vector2(l, -70.0), Vector2(-l, -70.0), dark_wood_color, 4.0)
	# Deck: planks seen edge-on.
	var deck := Rect2(l, 0, width, thickness)
	draw_rect(deck, wood_color)
	var x := l + 60.0
	while x < -l:
		draw_line(Vector2(x, 2), Vector2(x, thickness - 2), dark_wood_color, 2.0)
		x += 60.0
	draw_rect(deck, edge_color, false, 3.0)
