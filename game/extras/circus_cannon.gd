class_name CircusCannon
extends Node2D
## A circus cannon. Stand in front of it and press up (W, the up arrow, the
## left stick up): you are fired across the tent. Origin = floor middle.

## Which way it fires (1 = right, -1 = left).
@export var facing := 1.0
## Launch speed (unscaled px/s), up and across.
@export var launch_velocity := Vector2(760, -1350)
var _cool := 0.0
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	_cool = maxf(0.0, _cool - delta)
	queue_redraw()
	if _cool > 0.0:
		return
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null or a.dead or a.airborne or a.climbing or a.control != Archer.Controller.HUMAN or not a.active:
			continue
		if absf(a.global_position.x - global_position.x) > 45.0 or absf(a.global_position.y - global_position.y) > 14.0:
			continue
		if a.move.get_vertical() < 0:
			_fire(a)
			return


func _fire(a: Archer) -> void:
	_cool = 1.0
	var sc := a._scale()
	var muzzle := global_position + Vector2(facing * 40.0, -90.0)
	a.global_position = muzzle + Vector2(0, 40)
	a.launch(Vector2(facing * launch_velocity.x, launch_velocity.y) * sc)
	var scene := get_tree().current_scene
	FloatingText.spawn(scene, muzzle + Vector2(0, -50), "BOOM!", Color(1.0, 0.85, 0.3), 46)
	HitSpark.spawn(scene, muzzle, Color(0.6, 0.6, 0.6), 20)
	Confetti.spawn(scene, muzzle, 24, 380.0)
	for cam in get_tree().get_nodes_in_group(&"shake_camera"):
		cam.call(&"shake", 0.3)


func _draw() -> void:
	var f := facing
	var edge := Color(0.08, 0.08, 0.1)
	draw_rect(Rect2(-40, -30, 80, 30), Color(0.25, 0.35, 0.7))
	draw_rect(Rect2(-40, -30, 80, 30), edge, false, 3.0)
	for x in [-26.0, 26.0]:
		draw_circle(Vector2(x, -6), 12.0, edge)
		draw_circle(Vector2(x, -6), 8.0, Color(0.95, 0.8, 0.2))
	draw_set_transform(Vector2(0, -36), -f * 0.95)
	var barrel := Rect2(-30 if f > 0 else -70, -22, 100, 44)
	draw_rect(barrel, Color(0.85, 0.2, 0.2))
	for k in 3:
		var x := barrel.position.x + 18 + k * 28
		draw_rect(Rect2(x, -22, 10, 44), Color(1.0, 0.9, 0.3))
	draw_rect(barrel, edge, false, 3.0)
	draw_set_transform(Vector2.ZERO)
	if _cool <= 0.0:
		var pulse := 0.6 + 0.4 * sin(_t * 4.0)
		draw_string(ThemeDB.fallback_font, Vector2(-30, -112), "UP!", HORIZONTAL_ALIGNMENT_CENTER, 60, 22, Color(1, 1, 1, pulse))
