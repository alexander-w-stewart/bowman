class_name Chicken
extends ShootableArea
## A chicken pottering about on the ground, pecking. Walk near it and it runs.
## Kick it: it flaps off squawking. Shoot it: a puff of feathers.

## Something with height_at(x) (the level's Ground).
var ground: Node
var min_x := -INF
var max_x := INF

var _dir := 1.0
var _speed := 40.0
var _peck := 0.0
var _t := 0.0
var _turn := 2.0
var _flying := false
var _velocity := Vector2.ZERO


## Adds `n` chickens on `ground` between min_x and max_x.
static func flock(parent: Node, n: int, min_x_: float, max_x_: float, ground_: Node) -> void:
	for i in n:
		var c := Chicken.new()
		c.ground = ground_
		c.min_x = min_x_
		c.max_x = max_x_
		c.position = Vector2(randf_range(min_x_, max_x_), 0)
		parent.add_child(c)


func _ready() -> void:
	size = Vector2(34, 34)
	super()
	add_to_group(&"kick_targets")
	_dir = [-1.0, 1.0].pick_random()
	_t = randf() * 5.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _flying:
		_velocity.y += 500.0 * delta
		position += _velocity * delta
		if _t > 4.0:
			queue_free()
		return
	_turn -= delta
	_speed = 40.0
	# Archers coming close make it run away.
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a and not a.dead and absf(a.global_position.x - global_position.x) < 150.0 and absf(a.global_position.y - global_position.y) < 120.0:
			_dir = signf(global_position.x - a.global_position.x)
			_speed = 230.0
	if _turn <= 0.0:
		_turn = randf_range(1.5, 4.0)
		if randf() < 0.4:
			_dir = -_dir
		_peck = 0.6 if randf() < 0.5 else 0.0
	if _peck > 0.0 and _speed < 100.0:
		_peck -= delta
	else:
		position.x += _dir * _speed * delta
	if position.x < min_x or position.x > max_x:
		position.x = clampf(position.x, min_x, max_x)
		_dir = -_dir
	if ground and ground.has_method(&"height_at"):
		global_position.y = ground.height_at(global_position.x) - size.y * 0.5 + 2.0


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	arrow.pass_through_once = true
	HitSpark.spawn(get_parent(), global_position, Color(1, 1, 1), 30)
	HitSpark.spawn(get_parent(), global_position, Color(0.95, 0.85, 0.65), 12)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "POOF!", Color(1, 1, 1), 32)
	queue_free()


func kicked(impulse: Vector2, _point: Vector2, _by: Node) -> void:
	if _flying:
		return
	_flying = true
	_t = 0.0
	remove_from_group(&"kick_targets")
	_dir = signf(impulse.x) if impulse.x != 0.0 else 1.0
	_velocity = Vector2(_dir * 420.0, -650.0)
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "BAWK!", Color(1, 0.95, 0.7), 36)
	HitSpark.spawn(get_parent(), global_position, Color(1, 1, 1), 10)


func _draw() -> void:
	var f := _dir
	var edge := Color(0.08, 0.08, 0.1)
	var bob := sin(_t * 12.0) * 1.5 if _speed > 50.0 else 0.0
	var peck := 8.0 if _peck > 0.0 and int(_t * 6.0) % 2 == 0 else 0.0
	# Legs.
	if not _flying:
		var step := sin(_t * 14.0) * 4.0 if _speed > 50.0 else 0.0
		draw_line(Vector2(-3, 6), Vector2(-3 + step, 16), Color(0.95, 0.6, 0.1), 2.5)
		draw_line(Vector2(3, 6), Vector2(3 - step, 16), Color(0.95, 0.6, 0.1), 2.5)
	draw_circle(Vector2(0, bob), 12.0, Color(0.98, 0.97, 0.94))
	draw_circle(Vector2(0, bob), 12.0, edge, false, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-f * 10, -2 + bob), Vector2(-f * 18, -10 + bob), Vector2(-f * 14, 2 + bob)]), Color(0.98, 0.97, 0.94))
	var head := Vector2(f * 11, -10 + peck + bob)
	draw_circle(head, 6.5, Color(0.98, 0.97, 0.94))
	draw_circle(head + Vector2(0, -6), 3.0, Color(0.9, 0.15, 0.15))
	draw_colored_polygon(PackedVector2Array([head + Vector2(f * 5, -1), head + Vector2(f * 11, 1), head + Vector2(f * 5, 3)]), Color(0.95, 0.6, 0.1))
	draw_circle(head + Vector2(f * 2, -2), 1.4, edge)
	# Wing.
	var flap := sin(_t * 30.0) * 8.0 if _flying or _speed > 50.0 else 0.0
	draw_line(Vector2(-f * 2, bob), Vector2(-f * 9, bob - 4 - flap), Color(0.85, 0.83, 0.8), 4.0)
