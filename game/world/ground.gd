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
## The drawing (not the collision) carries on flat this far past both ends, so
## a wide screen never shows where the ground stops.
@export var overdraw := 4000.0

var _shape: CollisionPolygon2D


func _ready() -> void:
	_rebuild()


func _polygon(line: PackedVector2Array) -> PackedVector2Array:
	var poly := line.duplicate()
	if poly.size() < 2:
		return PackedVector2Array()
	poly.append(Vector2(line[line.size() - 1].x, bottom_y))
	poly.append(Vector2(line[0].x, bottom_y))
	return poly


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	if _shape == null:
		_shape = CollisionPolygon2D.new()
		add_child(_shape)
	_shape.polygon = _polygon(surface)


## Surface height (y) at a given local x.
func height_at(x: float) -> float:
	for i in range(1, surface.size()):
		var a := surface[i - 1]
		var b := surface[i]
		if x <= b.x:
			return lerpf(a.y, b.y, clampf((x - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
	return surface[surface.size() - 1].y if surface.size() > 0 else 0.0


func _draw() -> void:
	if surface.size() < 2:
		return
	var line := surface.duplicate()
	line.insert(0, surface[0] - Vector2(overdraw, 0))
	line.append(surface[surface.size() - 1] + Vector2(overdraw, 0))
	var poly := _polygon(line)
	draw_colored_polygon(poly, dirt_color)
	# A grass band following the surface.
	var grass := line.duplicate()
	for i in range(line.size() - 1, -1, -1):
		grass.append(line[i] + Vector2(0, 28))
	draw_colored_polygon(grass, fill_color)
	draw_polyline(line, edge_color, edge_width, true)
