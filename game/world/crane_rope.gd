@tool
class_name CraneRope
extends StaticBody2D
## A rope hanging from a crane to a load. Shoot it and it snaps: the load
## (anything with drop()) falls. Origin = the top (hook on the jib); it hangs
## `length` straight down. Solid on layer 1 so arrows hit it.

signal cut(rope: CraneRope)

enum Look { ROPE, CHAIN, BALLOON, BRANCH }

## ROPE with a hook block on a jib; CHAIN from a ceiling; BALLOON floating
## above the load (origin = the balloon, popped when shot); BRANCH: a rope
## tied to a tree branch.
@export var look := Look.ROPE:
	set(v):
		look = v
		queue_redraw()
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
	if look == Look.CHAIN:
		var n := int(length / 14.0) if not is_cut else 2
		for i in n:
			var c := Vector2(0, i * 14.0 + 7.0)
			if i % 2 == 0:
				draw_rect(Rect2(c - Vector2(5, 8), Vector2(10, 16)), Color(0.35, 0.35, 0.38), false, 3.0)
			else:
				draw_line(c - Vector2(0, 8), c + Vector2(0, 8), Color(0.35, 0.35, 0.38), 3.0)
		return
	if look == Look.BALLOON:
		if is_cut:
			return
		draw_line(Vector2(0, 30), Vector2(0, length), Color(0.3, 0.3, 0.3), 2.0)
		var col: Color = [Color(0.9, 0.25, 0.25), Color(0.25, 0.5, 0.9), Color(0.95, 0.8, 0.2)][get_instance_id() % 3]
		draw_set_transform(Vector2(0, 0), 0.0, Vector2(0.85, 1.0))
		draw_circle(Vector2.ZERO, 30.0, col)
		draw_circle(Vector2.ZERO, 30.0, Color(0.08, 0.08, 0.1), false, 3.0)
		draw_circle(Vector2(-10, -10), 7.0, Color(1, 1, 1, 0.5))
		draw_set_transform(Vector2.ZERO)
		return
	if look == Look.BRANCH:
		draw_line(Vector2.ZERO, Vector2(0, 8 if is_cut else length), rope_color, 4.0)
		return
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
