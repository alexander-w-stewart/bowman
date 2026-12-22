class_name Wave
extends Node2D
## A rush of water along the ground: sweeps loose boxes along and knocks
## archers it reaches off their feet (once each, with some damage).
## Origin = ground; moves along `direction`.

@export var speed := 700.0
@export var height := 110.0
@export var distance := 1400.0
@export var damage := 15.0

var direction := 1
var _travelled := 0.0
var _hit: Array = []


func _ready() -> void:
	z_index = 4


func _physics_process(delta: float) -> void:
	var step := speed * delta
	position.x += direction * step
	_travelled += step
	var front := global_position.x
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null or a.dead or a in _hit:
			continue
		if absf(a.global_position.x - front) < 60.0 and a.global_position.y > global_position.y - height - 40.0:
			_hit.append(a)
			a.health.damage(damage, self)
			a.knockback(Vector2(direction * 650.0, -420.0))
	var q := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(90, height)
	q.shape = shape
	q.transform = Transform2D(0.0, global_position + Vector2(0, -height * 0.5))
	q.collision_mask = 1
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 16):
		var body := hit.collider as RigidBody2D
		if body and not body.freeze:
			body.sleeping = false
			body.apply_central_impulse(Vector2(direction * 260.0, -60.0) * body.mass * delta * 8.0)
	if _travelled > distance:
		modulate.a -= delta * 3.0
		if modulate.a <= 0.0:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var d := float(direction)
	var back := -d * minf(_travelled, 500.0)
	var pts := PackedVector2Array([Vector2(back, 4)])
	var n := 12
	for i in n + 1:
		var t := i / float(n)
		var x := lerpf(back, 0.0, t)
		pts.append(Vector2(x, -20.0 - (height - 20.0) * pow(t, 2.0) + sin(t * 9.0 + _travelled * 0.05) * 6.0))
	pts.append(Vector2(d * 20.0, 4))
	if absf(back) < 30.0:
		return
	draw_colored_polygon(pts, Color(0.25, 0.55, 0.85, 0.85))
	draw_polyline(pts.slice(1), Color(0.9, 0.97, 1.0), 4.0)
