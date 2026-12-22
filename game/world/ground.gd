@tool
class_name Ground
extends StaticBody2D
## Solid ground drawn from a surface line. Edit `surface` in the inspector
## (points left to right); the fill and collision are built from it.

@export var surface := PackedVector2Array([Vector2(-400, 980), Vector2(2320, 980)]):
	set(v):
		surface = v
		_rebuild()
## How far down the fill goes.
@export var bottom_y := 2600.0:
	set(v):
		bottom_y = v
		_rebuild()
@export var fill_color := Color(0.33, 0.5, 0.25):
	set(v):
		fill_color = v
		queue_redraw()
@export var dirt_color := Color(0.42, 0.33, 0.22):
	set(v):
		dirt_color = v
		queue_redraw()
@export var edge_color := Color(0.08, 0.08, 0.1):
	set(v):
		edge_color = v
		queue_redraw()
@export var edge_width := 6.0

var _shape: CollisionPolygon2D


func _ready() -> void:
	_rebuild()


func _polygon() -> PackedVector2Array:
	var poly := surface.duplicate()
	if poly.size() < 2:
		return PackedVector2Array()
	poly.append(Vector2(surface[surface.size() - 1].x, bottom_y))
	poly.append(Vector2(surface[0].x, bottom_y))
	return poly


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	if _shape == null:
		_shape = CollisionPolygon2D.new()
		add_child(_shape)
	_shape.polygon = _polygon()


## Surface height (y) at a given local x.
func height_at(x: float) -> float:
	for i in range(1, surface.size()):
		var a := surface[i - 1]
		var b := surface[i]
		if x <= b.x:
			return lerpf(a.y, b.y, clampf((x - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	return surface[surface.size() - 1].y if surface.size() > 0 else 0.0


func _draw() -> void:
	var poly := _polygon()
	if poly.is_empty():
		return
	draw_colored_polygon(poly, dirt_color)
	# A grass band following the surface.
	var grass := surface.duplicate()
	for i in range(surface.size() - 1, -1, -1):
		grass.append(surface[i] + Vector2(0, 28))
	draw_colored_polygon(grass, fill_color)
	draw_polyline(surface, edge_color, edge_width, true)
