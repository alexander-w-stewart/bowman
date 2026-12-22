@tool
class_name SwingPlatform
extends MovingPlatform
## A circus trapeze you can stand on: a short plank hung on two ropes from a
## pivot, swinging from side to side and carrying whoever rides it.
## Origin = the pivot.

@export var rope_length := 320.0
@export var width := 130.0
## Swing amplitude (radians) and period (seconds).
@export var amplitude := 0.75
@export var period := 3.4
@export var phase := 0.0
@export var bar_color := Color(0.85, 0.2, 0.2)

var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 14)
	_shape.shape = rect
	add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	super()
	_place(0.0)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_prev = global_transform
	_time += delta
	_place(_time)


## The body itself stays at the pivot (no rotation); the plank shape moves
## along the arc. Riders are carried with the plank's velocity.
func _place(t: float) -> void:
	var a := sin(t / period * TAU + phase) * amplitude
	_shape.position = Vector2(sin(a), cos(a)) * rope_length
	queue_redraw()


func carry_velocity(_point: Vector2) -> Vector2:
	var t := _time
	var w := TAU / period
	var a := sin(t * w + phase) * amplitude
	var da := cos(t * w + phase) * amplitude * w
	return Vector2(cos(a), -sin(a)) * rope_length * da


func _draw() -> void:
	if _shape == null:
		return
	var p := _shape.position
	var side := Vector2(width * 0.5, 0)
	for s in [-1.0, 1.0]:
		draw_line(Vector2(s * 6.0, 0), p + side * s * 0.8, Color(0.3, 0.28, 0.25), 3.0)
	var bar := Rect2(p - Vector2(width * 0.5, 7), Vector2(width, 14))
	draw_rect(bar, bar_color)
	draw_rect(bar, Color(0.08, 0.08, 0.1), false, 3.0)
	draw_circle(Vector2.ZERO, 8.0, Color(0.6, 0.6, 0.65))
