@tool
class_name Cabin
extends StaticBody2D
## A two-storey log cabin seen from the side, cut away so the upper room is
## visible. An archer stands in the upper room and shoots out of the window in
## the side wall that faces `window_side`. Walls, floor, ceiling and roof are
## solid (arrows stick in them); the window is the only way out.
##
## The node's origin is on the ground at the middle of the cabin. Give it to an
## Archer as `ground`: height_at() returns the room floor.

## Which side wall has the window: 1 = right, -1 = left.
@export_enum("Left:-1", "Right:1") var window_side := 1:
	set(v):
		window_side = v
		_rebuild()
## Outer width of the cabin.
@export var width := 560.0:
	set(v):
		width = v
		_rebuild()
## Height of the ground storey (the room floor is this far above the ground).
@export var storey_height := 230.0:
	set(v):
		storey_height = v
		_rebuild()
## Inside height of the upper room.
@export var room_height := 380.0:
	set(v):
		room_height = v
		_rebuild()
@export var wall_thickness := 34.0:
	set(v):
		wall_thickness = v
		_rebuild()
@export var ceiling_thickness := 26.0:
	set(v):
		ceiling_thickness = v
		_rebuild()
## Window sill and top, measured up from the room floor. At the duel's 1.2
## scale a crouching archer's head is below the sill, a standing one's
## shoulder just above it.
@export var window_sill := 125.0:
	set(v):
		window_sill = v
		_rebuild()
@export var window_top := 320.0:
	set(v):
		window_top = v
		_rebuild()
@export var roof_height := 170.0:
	set(v):
		roof_height = v
		_rebuild()
@export var roof_overhang := 50.0:
	set(v):
		roof_overhang = v
		_rebuild()

@export_group("Colours")
@export var log_color := Color(0.62, 0.42, 0.24)
@export var log_line_color := Color(0.45, 0.29, 0.16)
@export var interior_color := Color(0.36, 0.25, 0.15)
@export var interior_line_color := Color(0.3, 0.2, 0.12)
@export var roof_color := Color(0.42, 0.2, 0.14)
@export var roof_line_color := Color(0.32, 0.14, 0.1)
@export var door_color := Color(0.28, 0.18, 0.1)
@export var edge_color := Color(0.08, 0.08, 0.1)
@export var edge_width := 5.0
@export var log_spacing := 26.0

## Draw order of the walls, roof and ground storey: above the archers, so a
## bow never shows through a wall (only through the window).
@export var front_z_index := 5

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


# --- geometry (local coordinates, y up is negative) -------------------------

func _floor_y() -> float:
	return -storey_height


func _room_top() -> float:
	return _floor_y() - room_height


func _half() -> float:
	return width * 0.5


## Room floor height (global y) for an Archer's `ground`.
func height_at(_global_x: float) -> float:
	return to_global(Vector2(0, _floor_y())).y


## Global x range an archer standing in the room may walk in, keeping `margin`
## from the inner walls.
func walk_range(margin := 45.0) -> Vector2:
	var l := to_global(Vector2(-_half() + wall_thickness + margin, 0)).x
	var r := to_global(Vector2(_half() - wall_thickness - margin, 0)).x
	return Vector2(minf(l, r), maxf(l, r))


## Global position of the middle of the window opening.
func window_center() -> Vector2:
	var x := (_half() - wall_thickness * 0.5) * window_side
	return to_global(Vector2(x, _floor_y() - (window_sill + window_top) * 0.5))


func _solid_rects() -> Array[Rect2]:
	var h := _half()
	var w := wall_thickness
	var f := _floor_y()
	var top := _room_top()
	var rects: Array[Rect2] = []
	rects.append(Rect2(-h, f, width, storey_height))  # ground storey and floor
	rects.append(Rect2(-h, top - ceiling_thickness, width, ceiling_thickness))  # ceiling
	for side in [-1, 1]:
		var x := -h if side == -1 else h - w
		if side == window_side:
			rects.append(Rect2(x, f - window_sill, w, window_sill))  # below the window
			rects.append(Rect2(x, top, w, room_height - window_top))  # above it
		else:
			rects.append(Rect2(x, top, w, room_height))
	return rects


func _roof_polygon() -> PackedVector2Array:
	var base := _room_top() - ceiling_thickness
	var h := _half() + roof_overhang
	return PackedVector2Array([Vector2(-h, base), Vector2(0, base - roof_height), Vector2(h, base)])


func _rebuild() -> void:
	queue_redraw()
	if is_inside_tree():
		_front_layer().queue_redraw()
	if not is_inside_tree() or Engine.is_editor_hint():
		return
	# Shapes must be direct children of the body to count.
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

func _draw() -> void:
	var h := _half()
	var f := _floor_y()
	var top := _room_top()
	# Room interior (back wall): darker vertical boards.
	var inner := Rect2(-h + wall_thickness, top, width - wall_thickness * 2.0, room_height)
	draw_rect(inner, interior_color)
	var x := -h + wall_thickness + 40.0
	while x < h - wall_thickness:
		draw_line(Vector2(x, top), Vector2(x, f), interior_line_color, 3.0)
		x += 44.0
	# A lantern hanging from the ceiling.
	draw_line(Vector2(0, top), Vector2(0, top + 60), edge_color, 3.0)
	draw_circle(Vector2(0, top + 76), 34.0, Color(1.0, 0.85, 0.45, 0.18))
	draw_rect(Rect2(-10, top + 60, 20, 30), Color(1.0, 0.82, 0.4))
	draw_rect(Rect2(-10, top + 60, 20, 30), edge_color, false, 3.0)


## Walls, ground storey, window boards and roof, drawn on the Front layer.
func _draw_front() -> void:
	var c := _front
	var h := _half()
	var f := _floor_y()
	# Solid log parts.
	for r in _solid_rects():
		_logs(c, r)
	# Ground-storey door, under the side away from the window.
	var dx := -window_side * (h - 130.0)
	var door := Rect2(dx - 45, -150, 90, 150)
	c.draw_rect(door, door_color)
	c.draw_rect(door, edge_color, false, 4.0)
	c.draw_circle(Vector2(dx + 26 * window_side, -75), 5.0, Color(0.85, 0.7, 0.3))
	# A small ground-storey window on the window side.
	var gw := Rect2(window_side * (h - 140.0) - 40, -170, 80, 70)
	c.draw_rect(gw, Color(0.2, 0.25, 0.3))
	c.draw_rect(gw, edge_color, false, 4.0)
	c.draw_line(gw.position + Vector2(40, 0), gw.position + Vector2(40, 70), edge_color, 3.0)
	# Window sill and lintel boards sticking out of the wall.
	var wx := h - wall_thickness if window_side == 1 else -h - 14.0
	var board_w := wall_thickness + 14.0
	var sill := Rect2(wx, f - window_sill, board_w, 12)
	var lintel := Rect2(wx, f - window_top - 12, board_w, 12)
	for b in [sill, lintel]:
		c.draw_rect(b, log_line_color)
		c.draw_rect(b, edge_color, false, 3.0)
	# An open shutter hanging below the sill, outside.
	var sx := h + 6.0 if window_side == 1 else -h - 26.0
	var shutter := Rect2(sx, f - window_sill + 14, 20, (window_top - window_sill) * 0.8)
	c.draw_rect(shutter, log_color.darkened(0.15))
	c.draw_rect(shutter, edge_color, false, 3.0)
	# Floor line and room outline.
	c.draw_line(Vector2(-h, f), Vector2(h, f), edge_color, edge_width)
	# Roof.
	var roof := _roof_polygon()
	c.draw_colored_polygon(roof, roof_color)
	var base := roof[0].y
	var y := base - 30.0
	while y > base - roof_height + 20.0:
		var t := (base - y) / roof_height
		var half_w := (h + roof_overhang) * (1.0 - t)
		c.draw_line(Vector2(-half_w, y), Vector2(half_w, y), roof_line_color, 3.0)
		y -= 30.0
	var closed := roof.duplicate()
	closed.append(roof[0])
	c.draw_polyline(closed, edge_color, edge_width, true)


## A block of horizontal logs.
func _logs(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r, log_color)
	var y := r.end.y - log_spacing
	while y > r.position.y + 2.0:
		c.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), log_line_color, 3.0)
		y -= log_spacing
	c.draw_rect(r, edge_color, false, edge_width * 0.7)
