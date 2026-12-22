class_name RubberDuck
extends ShootableArea
## A rubber duck bobbing on the sea. Shoot it: SQUEAK, and it spins.

var sea: Sea
var min_x := -INF
var max_x := INF
var _dir := 1.0
var _spin := 0.0


func _ready() -> void:
	size = Vector2(40, 34)
	super()
	z_index = 5


func _process(delta: float) -> void:
	position.x += _dir * 25.0 * delta
	if position.x < min_x or position.x > max_x:
		_dir = -_dir
	if sea:
		var lx := global_position.x - sea.global_position.x
		global_position.y = sea.global_position.y + sin(lx * 0.012 + sea._t * 1.6) * 9.0 + sin(lx * 0.031 - sea._t) * 4.0 - 8.0
	if _spin > 0.0:
		_spin -= delta
		rotation += delta * 14.0
	else:
		rotation = lerp_angle(rotation, sin(Time.get_ticks_msec() / 400.0) * 0.12, 0.2)
	queue_redraw()


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	arrow.pass_through_once = true
	_spin = 0.9
	_dir = -_dir
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -40), "SQUEAK!", Color(1.0, 0.9, 0.3), 36)


func _draw() -> void:
	var f := _dir
	var yellow := Color(1.0, 0.85, 0.15)
	var edge := Color(0.08, 0.08, 0.1)
	draw_circle(Vector2(0, 2), 14.0, yellow)
	draw_circle(Vector2(0, 2), 14.0, edge, false, 2.0)
	draw_circle(Vector2(f * 9, -12), 8.0, yellow)
	draw_circle(Vector2(f * 9, -12), 8.0, edge, false, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(f * 15, -14), Vector2(f * 24, -10), Vector2(f * 15, -8)]), Color(1.0, 0.5, 0.1))
	draw_circle(Vector2(f * 11, -14), 1.8, edge)
	draw_line(Vector2(-f * 6, 0), Vector2(f * 4, 4), Color(0.9, 0.7, 0.1), 3.0)
