@tool
class_name Warehouse
extends StaticBody2D
## A big warehouse seen from the side with the front cut away. The two end
## walls, the ceiling and the roof are solid (arrows stick in them); the floor
## is the level's Ground. Fill it with Crates.
##
## The node's origin is on the floor at the middle of the hall.

## Inside width and height of the hall.
@export var width := 2200.0:
	set(v):
		width = v
		_rebuild()
@export var height := 620.0:
	set(v):
		height = v
		_rebuild()
@export var wall_thickness := 60.0:
	set(v):
		wall_thickness = v
		_rebuild()
@export var ceiling_thickness := 40.0:
	set(v):
		ceiling_thickness = v
		_rebuild()
@export var roof_height := 130.0:
	set(v):
		roof_height = v
		_rebuild()
## Distance between the steel columns on the back wall.
@export var bay_width := 360.0:
	set(v):
		bay_width = v
		_rebuild()
## Draw order of the end walls, ceiling and roof (above archers and boxes).
@export var front_z_index := 5

@export_group("Colours")
@export var back_wall_color := Color(0.46, 0.43, 0.42)
@export var brick_line_color := Color(0.4, 0.37, 0.36)
@export var column_color := Color(0.3, 0.33, 0.38)
@export var wall_color := Color(0.62, 0.33, 0.25)
@export var wall_line_color := Color(0.5, 0.26, 0.2)
@export var roof_color := Color(0.33, 0.36, 0.4)
@export var roof_line_color := Color(0.26, 0.28, 0.32)
@export var window_color := Color(0.75, 0.86, 0.95)
@export var light_color := Color(1.0, 0.95, 0.75, 0.12)
@export var lamp_color := Color(1.0, 0.85, 0.45)
@export var edge_color := Color(0.08, 0.08, 0.1)
@export var edge_width := 5.0

var _shapes: Array[Node] = []
var _front: Node2D


func _ready() -> void:
	_rebuild()


func _front_layer() -> Node2D:
	if _front == null:
		_front = Node2D.new()
		_front.name = "Front"
		_front.z_index = front_z_index
		_front.draw.connect(_draw_front)
		add_child(_front, false, Node.INTERNAL_MODE_FRONT)
	return _front


func _half() -> float:
	return width * 0.5


## Global x range inside the hall, keeping `margin` from the end walls.
func inner_range(margin := 40.0) -> Vector2:
	var l := to_global(Vector2(-_half() + margin, 0)).x
	var r := to_global(Vector2(_half() - margin, 0)).x
	return Vector2(minf(l, r), maxf(l, r))


func _solid_rects() -> Array[Rect2]:
	var h := _half()
	var w := wall_thickness
	var top := -height
	return [
		Rect2(-h - w, top - ceiling_thickness, w, height + ceiling_thickness + 40.0),  # left wall
		Rect2(h, top - ceiling_thickness, w, height + ceiling_thickness + 40.0),  # right wall
		Rect2(-h - w, top - ceiling_thickness, width + w * 2.0, ceiling_thickness),  # ceiling
	]


func _roof_polygon() -> PackedVector2Array:
	var base := -height - ceiling_thickness
	var h := _half() + wall_thickness + 30.0
	return PackedVector2Array([Vector2(-h, base), Vector2(-h + 120.0, base - roof_height),
		Vector2(h - 120.0, base - roof_height), Vector2(h, base)])


func _rebuild() -> void:
	queue_redraw()
	if is_inside_tree():
		_front_layer().queue_redraw()
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	for old in _shapes:
		old.queue_free()
	_shapes.clear()
	for r in _solid_rects():
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		cs.shape = rect
		cs.position = r.get_center()
		add_child(cs)
		_shapes.append(cs)
	var roof := CollisionPolygon2D.new()
	roof.polygon = _roof_polygon()
	add_child(roof)
	_shapes.append(roof)


# --- drawing -----------------------------------------------------------------

## The high windows on the back wall, as global rects.
func window_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var h := _half()
	var bays := maxi(1, int(width / bay_width))
	var bw := width / bays
	for i in bays:
		var cx := -h + bw * (i + 0.5)
		out.append(Rect2(to_global(Vector2(cx - 70, -height + 50)), Vector2(140, 110)))
	return out


## Back wall, columns, windows, light and lamps (behind everything).
func _draw() -> void:
	var h := _half()
	var top := -height
	draw_rect(Rect2(-h, top, width, height), back_wall_color)
	# Brick courses.
	var row := 0
	var y := -28.0
	while y > top:
		draw_line(Vector2(-h, y), Vector2(h, y), brick_line_color, 2.0)
		var x := -h + (0.0 if row % 2 == 0 else 30.0)
		while x < h:
			draw_line(Vector2(x, y), Vector2(x, y + 28.0), brick_line_color, 2.0)
			x += 60.0
		y -= 28.0
		row += 1
	# High windows with light falling through them, one per bay.
	var bays := maxi(1, int(width / bay_width))
	var bw := width / bays
	for i in bays:
		var cx := -h + bw * (i + 0.5)
		var win := Rect2(cx - 70, top + 50, 140, 110)
		draw_rect(win, window_color)
		draw_line(win.position + Vector2(70, 0), win.position + Vector2(70, 110), edge_color, 3.0)
		draw_line(win.position + Vector2(0, 55), win.position + Vector2(140, 55), edge_color, 3.0)
		draw_rect(win, edge_color, false, 4.0)
		var shaft := PackedVector2Array([win.position + Vector2(0, 110), win.end,
			Vector2(cx + 70 + 180, 0), Vector2(cx - 70 + 180, 0)])
		draw_colored_polygon(shaft, light_color)
	# Steel columns between the bays.
	for i in bays + 1:
		var cx := -h + bw * i
		draw_rect(Rect2(cx - 14, top, 28, height), column_color)
		draw_rect(Rect2(cx - 14, top, 28, height), edge_color, false, 3.0)
	# Hanging lamps between the windows.
	for i in bays - 1:
		var cx := -h + bw * (i + 1)
		draw_line(Vector2(cx, top), Vector2(cx, top + 200), edge_color, 3.0)
		draw_circle(Vector2(cx, top + 222), 60.0, Color(lamp_color, 0.12))
		var shade := PackedVector2Array([Vector2(cx - 26, top + 222), Vector2(cx - 10, top + 200),
			Vector2(cx + 10, top + 200), Vector2(cx + 26, top + 222)])
		draw_colored_polygon(shade, column_color)
		draw_circle(Vector2(cx, top + 224), 8.0, lamp_color)
	# Painted floor line.
	draw_line(Vector2(-h, -30), Vector2(h, -30), Color(0.85, 0.7, 0.2, 0.6), 6.0)


## End walls, ceiling truss and roof (in front of archers and boxes).
func _draw_front() -> void:
	var c := _front
	var h := _half()
	for r: Rect2 in _solid_rects().slice(0, 2):
		c.draw_rect(r, wall_color)
		var y := r.end.y - 24.0
		while y > r.position.y:
			c.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), wall_line_color, 2.0)
			y -= 24.0
		c.draw_rect(r, edge_color, false, edge_width * 0.7)
	# Ceiling: a steel truss.
	var ceil := _solid_rects()[2]
	c.draw_rect(ceil, column_color)
	var x := ceil.position.x
	var up := true
	while x < ceil.end.x:
		var nx := minf(x + 40.0, ceil.end.x)
		c.draw_line(Vector2(x, ceil.end.y if up else ceil.position.y), Vector2(nx, ceil.position.y if up else ceil.end.y), edge_color, 2.0)
		up = not up
		x = nx
	c.draw_rect(ceil, edge_color, false, edge_width * 0.7)
	# Roof.
	var roof := _roof_polygon()
	c.draw_colored_polygon(roof, roof_color)
	var base := roof[0].y
	var ry := base - 26.0
	while ry > base - roof_height + 10.0:
		c.draw_line(Vector2(roof[0].x + (base - ry) * 120.0 / roof_height, ry), Vector2(roof[3].x - (base - ry) * 120.0 / roof_height, ry), roof_line_color, 3.0)
		ry -= 26.0
	var closed := roof.duplicate()
	closed.append(roof[0])
	c.draw_polyline(closed, edge_color, edge_width, true)
	# Floor edge across the hall.
	c.draw_line(Vector2(-h, 0), Vector2(h, 0), edge_color, edge_width)
