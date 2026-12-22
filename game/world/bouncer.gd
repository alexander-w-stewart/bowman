@tool
class_name Bouncer
extends StaticBody2D
## Something springy to land on: a shop's striped awning or a circus
## trampoline. Archers landing on it are thrown up at `bounce` px/s (meta
## "bounce", read by Archer). Solid on layer 1. Origin = top middle.

enum Look { AWNING, TRAMPOLINE }

@export var look := Look.AWNING:
	set(v):
		look = v
		queue_redraw()
@export var width := 200.0:
	set(v):
		width = v
		_rebuild()
@export var bounce := 1250.0:
	set(v):
		bounce = v
		set_meta(&"bounce", v)
## Awning: posts down to the ground this long (0 = none, e.g. on a wall).
@export var posts := 0.0
@export var stripe_a := Color(0.85, 0.2, 0.2)
@export var stripe_b := Color(0.96, 0.94, 0.88)
@export var edge_color := Color(0.08, 0.08, 0.1)

var _shape: CollisionShape2D
var _squash := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	set_meta(&"bounce", bounce)
	_rebuild()


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 14)
	_shape.shape = rect
	_shape.position = Vector2(0, 7)


## Called by Archer when it bounces off.
func bounced(_who: Node) -> void:
	_squash = 1.0


func _process(delta: float) -> void:
	if _squash > 0.0:
		_squash = maxf(0.0, _squash - delta * 4.0)
		queue_redraw()


func _draw() -> void:
	var l := -width * 0.5
	var sag := 10.0 * _squash
	if look == Look.AWNING:
		if posts > 0.0:
			for x in [l + 10.0, -l - 10.0]:
				draw_line(Vector2(x, 10), Vector2(x, posts), edge_color, 8.0)
				draw_line(Vector2(x, 10), Vector2(x, posts), Color(0.55, 0.38, 0.22), 4.0)
		var n := maxi(3, int(width / 34.0))
		var sw := width / n
		for i in n:
			var x := l + i * sw
			var pts := PackedVector2Array([Vector2(x, sag), Vector2(x + sw, sag), Vector2(x + sw, 26), Vector2(x + sw * 0.5, 36), Vector2(x, 26)])
			draw_colored_polygon(pts, stripe_a if i % 2 == 0 else stripe_b)
			pts.append(pts[0])
			draw_polyline(pts, edge_color, 2.5)
		draw_line(Vector2(l, sag), Vector2(-l, sag), edge_color, 4.0)
		return
	# Trampoline: frame, legs and a springy mat.
	for x in [l + 12.0, -l - 12.0]:
		draw_line(Vector2(x, 10), Vector2(x, 70), edge_color, 8.0)
		draw_line(Vector2(x, 10), Vector2(x, 70), Color(0.3, 0.3, 0.36), 4.0)
	var mat := PackedVector2Array([Vector2(l, 4), Vector2(0, 4 + sag * 2.0), Vector2(-l, 4)])
	draw_polyline(mat, edge_color, 10.0)
	draw_polyline(mat, Color(0.2, 0.25, 0.6), 6.0)
	draw_rect(Rect2(l - 4, 0, 14, 12), stripe_a)
	draw_rect(Rect2(-l - 10, 0, 14, 12), stripe_a)
