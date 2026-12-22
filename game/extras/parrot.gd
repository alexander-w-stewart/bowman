class_name Parrot
extends Node2D
## A parrot in a crow's nest. An arrow flying close scares it: it squawks and
## flies across to the other ship's nest. Lives as a child of a ship; `perches`
## are [ship, local spot] pairs it can fly between.

const LINES := ["SQUAWK!", "Pieces of eight!", "Arrr!", "Polly wants a cracker!", "Abandon ship!"]

var perches: Array = []
var _flying := false
var _from := Vector2.ZERO
var _to_index := 0
var _t := 0.0
var _anim := 0.0
var _facing := 1.0


func _process(delta: float) -> void:
	_anim += delta
	queue_redraw()
	if _flying:
		_t += delta / 1.8
		var target: Node2D = perches[_to_index][0]
		var to: Vector2 = target.to_global(perches[_to_index][1])
		var mid := (_from + to) * 0.5 + Vector2(0, -320)
		var u := minf(_t, 1.0)
		global_position = _from.lerp(mid, u).lerp(mid.lerp(to, u), u)
		_facing = signf(to.x - _from.x)
		if _t >= 1.0:
			_flying = false
			reparent(target)
			position = perches[_to_index][1]
		return
	for n in get_tree().get_nodes_in_group(&"arrows"):
		var arrow := n as Arrow
		if arrow.flying and arrow.global_position.distance_to(global_position) < 120.0:
			_fly_off()
			return


func _fly_off() -> void:
	var here := -1
	for i in perches.size():
		if perches[i][0] == get_parent():
			here = i
	if perches.size() < 2:
		return
	_to_index = (here + 1) % perches.size()
	_from = global_position
	_t = 0.0
	_flying = true
	var scene := get_tree().current_scene
	reparent(scene)
	z_index = 7
	FloatingText.spawn(scene, global_position + Vector2(0, -40), LINES.pick_random(), Color(0.5, 1.0, 0.5), 34)
	HitSpark.spawn(scene, global_position, Color(0.3, 0.8, 0.3), 8)


func _draw() -> void:
	var f := _facing
	var edge := Color(0.08, 0.08, 0.1)
	var green := Color(0.2, 0.7, 0.3)
	if _flying:
		var flap := sin(_anim * 18.0) * 14.0
		draw_line(Vector2(0, -8), Vector2(-f * 10, -24 - flap), green.darkened(0.2), 6.0)
		draw_circle(Vector2(0, -8), 9.0, green)
		draw_circle(Vector2(f * 9, -15), 6.0, Color(0.9, 0.2, 0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(f * 14, -17), Vector2(f * 20, -12), Vector2(f * 13, -11)]), Color(0.95, 0.8, 0.2))
		draw_line(Vector2(-f * 8, -6), Vector2(-f * 24, 0), Color(0.2, 0.4, 0.85), 5.0)
		return
	# Sitting upright on the rim.
	draw_line(Vector2(-3, -20), Vector2(-6, 6), Color(0.2, 0.4, 0.85), 6.0)
	var body := PackedVector2Array([Vector2(-8, -6), Vector2(8, -6), Vector2(6, -30), Vector2(-6, -30)])
	draw_colored_polygon(body, green)
	draw_circle(Vector2(0, -34), 8.0, Color(0.9, 0.2, 0.15))
	draw_circle(Vector2(f * 3, -36), 1.8, Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(f * 6, -36), Vector2(f * 13, -32), Vector2(f * 6, -29)]), Color(0.95, 0.8, 0.2))
	draw_line(Vector2(-3, -6), Vector2(-3, 0), edge, 2.0)
	draw_line(Vector2(3, -6), Vector2(3, 0), edge, 2.0)
