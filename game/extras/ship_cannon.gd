class_name ShipCannon
extends Node2D
## A cannon on a ship's deck, pointing at the other ship. Kick it to fire: the
## ball flies across and explodes where it lands. 10 s to reload.
## Lives as a child of the ship; `target` is the ship to aim at.

@export var reload_time := 10.0
@export var blast_radius := 150.0
@export var blast_damage := 30.0
var target: Node2D
var facing := 1.0
var _reload := 0.0
var _kick_cool := 0.0


func _ready() -> void:
	add_to_group(&"kick_targets")


func _process(delta: float) -> void:
	_reload = maxf(0.0, _reload - delta)
	_kick_cool = maxf(0.0, _kick_cool - delta)
	queue_redraw()


func kick_rect() -> Rect2:
	return Rect2(global_position + Vector2(-50, -50), Vector2(100, 50))


func kicked(_impulse: Vector2, _point: Vector2, by: Node) -> void:
	if _kick_cool > 0.0:
		return
	_kick_cool = 0.6
	var scene := get_tree().current_scene
	if _reload > 0.0:
		FloatingText.spawn(scene, global_position + Vector2(0, -70), "Reloading... %d" % ceili(_reload), Color(0.9, 0.9, 0.9), 30)
		return
	if target == null:
		return
	_reload = reload_time
	var muzzle := global_position + Vector2(facing * 50.0, -34.0)
	var aim := target.global_position + Vector2(randf_range(-120, 120), -20)
	var ball := Faller.new()
	ball.look = Faller.Look.BALL
	ball.radius = 10.0
	ball.damage = 0.0
	ball.gravity = 980.0
	ball.ignore = by
	ball.ignore_time = 9.0
	ball.velocity = _solve(muzzle, aim, ball.gravity, deg_to_rad(50.0))
	ball.no_collide_time = 0.6
	scene.add_child(ball)
	ball.global_position = muzzle
	var source := by
	ball.landed.connect(func(at: Vector2) -> void:
		Blast.explode(scene.get_tree(), scene.get_world_2d(), scene, at, blast_radius, blast_damage, source))
	FloatingText.spawn(scene, muzzle + Vector2(0, -40), "BOOM!", Color(1.0, 0.6, 0.2), 48)
	HitSpark.spawn(scene, muzzle, Color(0.5, 0.5, 0.5), 22)
	HitSpark.spawn(scene, muzzle, Color(1.0, 0.7, 0.2), 12)
	for cam in get_tree().get_nodes_in_group(&"shake_camera"):
		cam.call(&"shake", 0.4)


## Launch velocity at `angle` above the horizontal to land on `to`.
static func _solve(from: Vector2, to: Vector2, g: float, angle: float) -> Vector2:
	var dx := to.x - from.x
	var dy := to.y - from.y  # down is positive
	var c := cos(angle)
	var denom := 2.0 * c * c * (absf(dx) * tan(angle) - dy)
	var v := sqrt(maxf(g * dx * dx / maxf(denom, 1.0), 1.0))
	return Vector2(signf(dx) * v * c, -v * sin(angle))


func _draw() -> void:
	var f := facing
	var edge := Color(0.08, 0.08, 0.1)
	# Carriage and wheels.
	draw_rect(Rect2(-34, -22, 68, 16), Color(0.45, 0.3, 0.16))
	draw_rect(Rect2(-34, -22, 68, 16), edge, false, 3.0)
	for x in [-20.0, 20.0]:
		draw_circle(Vector2(x, -7), 9.0, edge)
		draw_circle(Vector2(x, -7), 5.0, Color(0.5, 0.35, 0.2))
	# Barrel, tilted up toward the target.
	draw_set_transform(Vector2(0, -30), -f * 0.35)
	draw_rect(Rect2(-36 if f > 0 else -18, -11, 54, 22), Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(-36 if f > 0 else -18, -11, 54, 22), edge, false, 3.0)
	draw_rect(Rect2((14 if f > 0 else -24), -13, 10, 26), Color(0.28, 0.28, 0.3))
	draw_set_transform(Vector2.ZERO)
	# Fuse: glowing when ready.
	var ready := _reload <= 0.0
	draw_line(Vector2(-f * 26, -38), Vector2(-f * 32, -48), edge, 2.0)
	if ready:
		draw_circle(Vector2(-f * 32, -48), 3.5 + sin(Time.get_ticks_msec() / 90.0), Color(1.0, 0.6, 0.1))
	else:
		draw_arc(Vector2(0, -64), 9.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - _reload / reload_time), 16, Color(0.9, 0.9, 0.9), 3.0)
