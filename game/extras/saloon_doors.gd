class_name SaloonDoors
extends Node2D
## Swinging saloon doors (we see them from the front: they fold in and out).
## They swing as people walk or arrows fly through. Kick them and they slap
## anyone on the other side. Origin = floor in the middle of the doorway.

@export var damage := 5.0
var _angle := 0.0
var _vel := 0.0
var _cool := 0.0


func _ready() -> void:
	add_to_group(&"kick_targets")


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a and a.walking and absf(a.global_position.x - global_position.x) < 40.0 and absf(a.global_position.y - global_position.y) < 30.0:
			_vel += 0.9
	for n in get_tree().get_nodes_in_group(&"arrows"):
		var arrow := n as Arrow
		if arrow.flying and Rect2(global_position + Vector2(-90, -140), Vector2(180, 90)).has_point(arrow.global_position):
			_vel += 3.0
	# A spring back to shut, with some wobble.
	_vel += -_angle * 30.0 * delta
	_vel *= 1.0 - 2.5 * delta
	_angle = clampf(_angle + _vel * delta, -1.4, 1.4)
	queue_redraw()


func kick_rect() -> Rect2:
	return Rect2(global_position + Vector2(-90, -140), Vector2(180, 140))


func kicked(impulse: Vector2, _point: Vector2, by: Node) -> void:
	if _cool > 0.0:
		return
	_cool = 0.5
	_vel += 14.0
	var dir := signf(impulse.x) if impulse.x != 0.0 else 1.0
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null or a == by or a.dead:
			continue
		var dx := (a.global_position.x - global_position.x) * dir
		if dx > -20.0 and dx < 150.0 and absf(a.global_position.y - global_position.y) < 60.0:
			a.health.damage(damage, by)
			a.knockback(Vector2(dir * 420.0, -220.0))
			FloatingText.spawn(get_parent(), a.head_point() + Vector2(0, -40), "SLAP!", Color(1.0, 0.8, 0.4), 40)


func _draw() -> void:
	var edge := Color(0.08, 0.08, 0.1)
	var wood := Color(0.82, 0.62, 0.4)
	var squash := absf(cos(_angle))
	for s: float in [-1.0, 1.0]:
		var hinge := s * 48.0
		var w := 40.0 * maxf(squash, 0.12)
		# Each door hangs from its outer hinge and folds toward it.
		var r := Rect2(hinge - w if s > 0 else hinge, -130, w, 70)
		draw_rect(r, wood if _angle * s >= 0.0 else wood.darkened(0.15))
		for k in 3:
			var x := r.position.x + r.size.x * (k + 1) / 4.0
			draw_line(Vector2(x, r.position.y + 6), Vector2(x, r.end.y - 6), wood.darkened(0.25), 2.0)
		draw_rect(r, edge, false, 3.0)
