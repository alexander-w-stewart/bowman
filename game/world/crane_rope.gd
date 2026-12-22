@tool
class_name CraneRope
extends StaticBody2D
## A rope hanging from a crane to a load. Shoot it and it snaps: the load
## (anything with drop()) falls. Origin = the top (hook on the jib); it hangs
## `length` straight down. Solid on layer 1 so arrows hit it.

signal cut(rope: CraneRope)

@export var length := 110.0:
	set(v):
		length = v
		_rebuild()
## How wide the rope is to hit (it is drawn thinner).
@export var hit_width := 16.0
@export var rope_color := Color(0.25, 0.22, 0.18)
@export var load_path: NodePath

var is_cut := false
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(hit_width, length)
	_shape.shape = rect
	_shape.position = Vector2(0, length * 0.5)


## Called by Arrow when it hits the rope.
func on_arrow_hit(arrow: Arrow, point: Vector2) -> void:
	if is_cut:
		return
	arrow.stick_on_hit = false
	snap.call_deferred(point)


## Cuts the rope at global `point` and drops the load.
func snap(point := Vector2.INF) -> void:
	if is_cut:
		return
	is_cut = true
	_shape.set_deferred(&"disabled", true)
	var at := global_position + Vector2(0, length * 0.5) if point == Vector2.INF else point
	HitSpark.spawn(get_parent(), at, rope_color, 10)
	var target := get_node_or_null(load_path)
	if target and target.has_method(&"drop"):
		target.call(&"drop")
	cut.emit(self)
	queue_redraw()


func _draw() -> void:
	if is_cut:
		# A frayed stub left on the hook.
		draw_line(Vector2.ZERO, Vector2(0, 22), rope_color, 5.0)
		draw_line(Vector2(0, 22), Vector2(-5, 30), rope_color, 3.0)
		draw_line(Vector2(0, 22), Vector2(5, 29), rope_color, 3.0)
	else:
		draw_line(Vector2.ZERO, Vector2(0, length), rope_color, 5.0)
	# Hook block on the jib.
	draw_rect(Rect2(-12, -10, 24, 14), Color(0.95, 0.75, 0.15))
	draw_rect(Rect2(-12, -10, 24, 14), Color(0.08, 0.08, 0.1), false, 3.0)
