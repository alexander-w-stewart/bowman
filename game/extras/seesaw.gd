class_name Seesaw
extends StaticBody2D
## A seesaw you can stand on. Land on one end from a height - or drop
## something heavy on it - and whoever stands on the other end is launched.
## Origin = floor under the pivot.

@export var width := 260.0
@export var pivot_height := 40.0
## Smallest landing speed (px/s) that launches the other end.
@export var min_impact := 450.0

var _tilt := 0.0
var _tilt_vel := 0.0
var _prev := {}
var _area: Area2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 12)
	shape.shape = r
	shape.position = Vector2(0, -pivot_height - 6)
	add_child(shape)
	# Heavy things falling onto an end.
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 1
	var a_shape := CollisionShape2D.new()
	var ar := RectangleShape2D.new()
	ar.size = Vector2(width, 40)
	a_shape.shape = ar
	a_shape.position = Vector2(0, -pivot_height - 30)
	_area.add_child(a_shape)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null:
			continue
		var was: Array = _prev.get(a, [false, 0.0])
		if was[0] and not a.airborne and a.floor_body == self and was[1] > min_impact * a._scale():
			_slam(a.global_position.x, was[1], a)
		_prev[a] = [a.airborne, a._vy]
	_tilt_vel += -_tilt * 40.0 * delta
	_tilt_vel *= 1.0 - 4.0 * delta
	_tilt += _tilt_vel * delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	var rb := body as RigidBody2D
	if rb and rb.linear_velocity.y > 250.0:
		_slam(rb.global_position.x, rb.linear_velocity.y * 1.6, null)


## Something landed at global x `x` with downward speed `speed`.
func _slam(x: float, speed: float, by: Archer) -> void:
	var side := signf(x - global_position.x)
	_tilt_vel += side * 6.0
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null or a == by or a.dead or a.airborne or a.floor_body != self:
			continue
		if signf(a.global_position.x - global_position.x) == -side:
			a.launch(Vector2(0, -clampf(700.0 + speed * 0.9, 900.0, 1800.0) * a._scale()))
			FloatingText.spawn(get_parent(), a.head_point() + Vector2(0, -40), "WHEEE!", Color(1, 1, 1), 40)
	# Boxes on the other end fly too.
	for b in _area.get_overlapping_bodies():
		var rb := b as RigidBody2D
		if rb and not rb.freeze and signf(rb.global_position.x - global_position.x) == -side:
			rb.sleeping = false
			rb.apply_central_impulse(Vector2(-side * 80.0, -clampf(500.0 + speed * 0.7, 600.0, 1400.0)) * rb.mass)


func _draw() -> void:
	var edge := Color(0.08, 0.08, 0.1)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(22, 0), Vector2(0, -pivot_height)]), Color(0.5, 0.5, 0.55))
	draw_polyline(PackedVector2Array([Vector2(-22, 0), Vector2(22, 0), Vector2(0, -pivot_height), Vector2(-22, 0)]), edge, 3.0)
	draw_set_transform(Vector2(0, -pivot_height - 6), clampf(_tilt, -0.25, 0.25))
	draw_rect(Rect2(-width * 0.5, -6, width, 12), Color(0.85, 0.3, 0.25))
	draw_rect(Rect2(-width * 0.5, -6, width, 12), edge, false, 3.0)
	for s in [-1.0, 1.0]:
		draw_line(Vector2(s * (width * 0.5 - 20), -6), Vector2(s * (width * 0.5 - 20), -22), edge, 4.0)
	draw_set_transform(Vector2.ZERO)
