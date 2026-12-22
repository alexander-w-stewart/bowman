class_name Faller
extends Node2D
## Something small falling or thrown (a pine cone, a lantern, a cannonball, a
## book): flies under gravity, hurts the first archer it meets, and stops on
## the first solid thing (layer 1). Then `landed` (or `hit_archer`) and it goes.

signal landed(at: Vector2)
signal hit_archer(archer: Archer)

enum Look { CONE, LANTERN, BALL, BOOK }

@export var look := Look.CONE
@export var gravity := 1400.0
@export var damage := 5.0
@export var radius := 10.0
@export var spin := 0.0
@export var color := Color(0.45, 0.3, 0.15)

var velocity := Vector2.ZERO
## Counted as the damage source (for kill credit).
var source: Node
## An archer it never hurts (whoever fired it), for a moment after launch.
var ignore: Node
var ignore_time := 0.4
## Flies through solid things for this long after launch (clears its own ship).
var no_collide_time := 0.0
var _done := false
var _age := 0.0


## The box an archer's body fills (global), standing, crouching or sliding.
static func archer_box(a: Archer) -> Rect2:
	var sc := a._scale()
	var h := a._body_height() * sc
	var w := a.body_width * sc
	return Rect2(a.global_position + Vector2(-w * 0.5, -h), Vector2(w, h))


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	velocity.y += gravity * delta
	var from := global_position
	var to := from + velocity * delta
	rotation += spin * delta
	var me := Rect2(to - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null or a.dead or (a == ignore and _age < ignore_time):
			continue
		if archer_box(a).intersects(me):
			global_position = to
			if damage > 0.0:
				a.health.damage(damage, source if source else self)
			hit_archer.emit(a)
			_finish(to)
			return
	var q := PhysicsRayQueryParameters2D.create(from, to + velocity.normalized() * radius, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q) if _age > no_collide_time else {}
	if not hit.is_empty():
		global_position = (hit.position as Vector2) - velocity.normalized() * radius
		_finish(global_position)
		return
	global_position = to
	queue_redraw()
	if global_position.y > 4000.0 or _age > 12.0:
		queue_free()


func _finish(at: Vector2) -> void:
	_done = true
	landed.emit(at)
	queue_free()


func _draw() -> void:
	var edge := Color(0.08, 0.08, 0.1)
	match look:
		Look.CONE:
			var pts := PackedVector2Array([Vector2(0, -radius * 1.3), Vector2(radius * 0.8, 0), Vector2(0, radius * 1.3), Vector2(-radius * 0.8, 0)])
			draw_colored_polygon(pts, color)
			for y in [-0.5, 0.0, 0.5]:
				draw_line(Vector2(-radius * 0.6, y * radius), Vector2(radius * 0.6, y * radius + 3), color.darkened(0.35), 2.0)
			pts.append(pts[0])
			draw_polyline(pts, edge, 2.0)
		Look.LANTERN:
			draw_circle(Vector2.ZERO, radius * 2.2, Color(1.0, 0.8, 0.3, 0.25))
			draw_rect(Rect2(-radius * 0.7, -radius, radius * 1.4, radius * 2.0), Color(1.0, 0.85, 0.4))
			draw_rect(Rect2(-radius * 0.7, -radius, radius * 1.4, radius * 2.0), edge, false, 2.5)
		Look.BALL:
			draw_circle(Vector2.ZERO, radius, Color(0.15, 0.15, 0.17))
			draw_circle(Vector2(-radius * 0.3, -radius * 0.3), radius * 0.25, Color(0.5, 0.5, 0.55))
		Look.BOOK:
			draw_rect(Rect2(-radius * 1.2, -radius * 0.8, radius * 2.4, radius * 1.6), color)
			draw_rect(Rect2(-radius * 1.2, -radius * 0.8, radius * 2.4, radius * 1.6), edge, false, 2.0)
			draw_line(Vector2(0, -radius * 0.8), Vector2(0, radius * 0.8), edge, 2.0)
