@tool
class_name Drawbridge
extends StaticBody2D
## A castle drawbridge. Raised, it stands upright as a wooden wall in front of
## the gate; shoot its chain (a CraneRope that drops this) and it swings down
## flat, slamming anyone in the way, and opens the way out.
## Origin = the hinge at the bottom; it falls toward `opens_to` (-1 / 1).

@export var length := 240.0
@export var thickness := 26.0
@export var opens_to := 1
@export var slam_damage := 30.0
@export var wood_color := Color(0.55, 0.36, 0.2)
@export var edge_color := Color(0.08, 0.08, 0.1)

var lowered := false
var _falling := false
var _angle := 0.0  # 0 = up, 1 = down
var _speed := 0.0
var _shape: CollisionShape2D
var _hit: Array = []


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(thickness, length)
	_shape.shape = r
	add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	_place()


## Called by the chain when it is cut.
func drop() -> void:
	_falling = true


func _physics_process(delta: float) -> void:
	if not _falling or lowered:
		return
	_speed += 4.0 * delta
	_angle = minf(1.0, _angle + _speed * delta)
	_place()
	# Slam archers under the swinging end.
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null or a.dead or a in _hit:
			continue
		var tip := global_position + _tip()
		if absf(a.global_position.x - tip.x) < 50.0 and a.global_position.y > tip.y - 30.0 and _angle > 0.6:
			_hit.append(a)
			a.health.damage(slam_damage, self)
			a.knockback(Vector2(opens_to * 400.0, -300.0))
	if _angle >= 1.0:
		lowered = true
		var cam := get_tree().get_first_node_in_group(&"shake_camera")
		if cam:
			cam.call(&"shake", 0.5)
		HitSpark.spawn(get_parent(), global_position + _tip(), wood_color, 20)


func _rot() -> float:
	return _angle * PI * 0.5 * opens_to


func _tip() -> Vector2:
	return Vector2(0, -length).rotated(_rot())


func _place() -> void:
	_shape.rotation = _rot()
	_shape.position = Vector2(0, -length * 0.5).rotated(_rot()) + Vector2(0, thickness * 0.5 * _angle)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, thickness * 0.5 * _angle), _rot())
	var r := Rect2(-thickness * 0.5, -length, thickness, length)
	draw_rect(r, wood_color)
	var y := -length + 30.0
	while y < 0.0:
		draw_line(Vector2(-thickness * 0.5, y), Vector2(thickness * 0.5, y), wood_color.darkened(0.3), 3.0)
		y += 30.0
	draw_rect(r, edge_color, false, 4.0)
	draw_circle(Vector2(0, -length + 12.0), 6.0, Color(0.4, 0.4, 0.42))
	draw_set_transform(Vector2.ZERO)
