@tool
class_name TowerCrane
extends StaticBody2D
## A yellow lattice tower crane: a mast standing on the ground and a jib
## across the top. Arrows fly through the lattice unless `solid` is on.
## Origin = foot of the mast.

@export var mast_height := 880.0:
	set(v):
		mast_height = v
		_rebuild()
@export var mast_width := 44.0:
	set(v):
		mast_width = v
		_rebuild()
## Jib reach to the left and right of the mast.
@export var jib_left := 900.0:
	set(v):
		jib_left = v
		_rebuild()
@export var jib_right := 900.0:
	set(v):
		jib_right = v
		_rebuild()
@export var jib_depth := 30.0
## Block arrows and bodies with the mast and jib (layer 1).
@export var solid := false
@export var steel_color := Color(0.95, 0.75, 0.15)
@export var edge_color := Color(0.08, 0.08, 0.1)

var _mast: CollisionShape2D
var _jib: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 if solid else 0
	collision_mask = 0
	_rebuild()


## Global y of the jib's underside (where ropes hang from).
func jib_bottom() -> float:
	return to_global(Vector2(0, -mast_height + jib_depth)).y


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _mast == null:
		_mast = CollisionShape2D.new()
		_jib = CollisionShape2D.new()
		add_child(_mast, false, Node.INTERNAL_MODE_FRONT)
		add_child(_jib, false, Node.INTERNAL_MODE_FRONT)
	var m := RectangleShape2D.new()
	m.size = Vector2(mast_width, mast_height)
	_mast.shape = m
	_mast.position = Vector2(0, -mast_height * 0.5)
	var j := RectangleShape2D.new()
	j.size = Vector2(jib_left + jib_right, jib_depth)
	_jib.shape = j
	_jib.position = Vector2((jib_right - jib_left) * 0.5, -mast_height + jib_depth * 0.5)


func _lattice(r: Rect2, vertical: bool) -> void:
	draw_rect(r, edge_color, false, 7.0)
	draw_rect(r, steel_color, false, 3.0)
	var step := r.size.x if vertical else r.size.y
	var n := int((r.size.y if vertical else r.size.x) / step)
	for i in n:
		var a: Vector2
		var b: Vector2
		if vertical:
			var y := r.position.y + i * step
			a = Vector2(r.position.x if i % 2 == 0 else r.end.x, y)
			b = Vector2(r.end.x if i % 2 == 0 else r.position.x, y + step)
		else:
			var x := r.position.x + i * step
			a = Vector2(x, r.position.y if i % 2 == 0 else r.end.y)
			b = Vector2(x + step, r.end.y if i % 2 == 0 else r.position.y)
		draw_line(a, b, edge_color, 6.0)
		draw_line(a, b, steel_color, 2.5)


func _draw() -> void:
	var top := -mast_height
	# Mast and jib.
	_lattice(Rect2(-mast_width * 0.5, top, mast_width, mast_height), true)
	_lattice(Rect2(-jib_left, top, jib_left + jib_right, jib_depth), false)
	# Cab and the peak with tie bars.
	var peak := Vector2(0, top - 110.0)
	for end in [Vector2(-jib_left * 0.75, top), Vector2(jib_right * 0.75, top)]:
		draw_line(peak, end, edge_color, 5.0)
		draw_line(peak, end, Color(0.4, 0.4, 0.42), 2.0)
	draw_line(Vector2(0, top), peak, edge_color, 10.0)
	draw_line(Vector2(0, top), peak, steel_color, 5.0)
	var cab := Rect2(-34, top + jib_depth, 40, 36)
	draw_rect(cab, steel_color)
	draw_rect(Rect2(cab.position + Vector2(6, 6), Vector2(20, 14)), Color(0.7, 0.85, 0.95))
	draw_rect(cab, edge_color, false, 3.0)
	# Concrete foot.
	draw_rect(Rect2(-60, -14, 120, 24), Color(0.6, 0.6, 0.58))
	draw_rect(Rect2(-60, -14, 120, 24), edge_color, false, 3.0)
