class_name GroundFire
extends Node2D
## A patch of flames on the floor (a dropped lantern). Burns archers standing
## in it (a few HP every half second) and sets off kegs. Origin = floor middle.

@export var width := 90.0
@export var duration := 4.0
@export var damage_per_second := 8.0

var _age := 0.0
var _tick := 0.0


func _process(delta: float) -> void:
	_age += delta
	_tick += delta
	queue_redraw()
	if _tick >= 0.5:
		_tick = 0.0
		var area := Rect2(global_position + Vector2(-width * 0.5, -70.0), Vector2(width, 70.0))
		for n in get_tree().get_nodes_in_group(&"archers"):
			var a := n as Archer
			if a and not a.dead and Faller.archer_box(a).intersects(area):
				a.health.damage(damage_per_second * 0.5, self)
		for n in get_parent().get_children():
			if n is ExplosiveKeg and area.grow(20.0).has_point((n as Node2D).global_position):
				(n as ExplosiveKeg).ignite(0.6)
	if _age >= duration:
		queue_free()


func _draw() -> void:
	var fade := clampf((duration - _age) / 0.6, 0.0, 1.0)
	var t := _age
	for i in 7:
		var x := lerpf(-width * 0.45, width * 0.45, i / 6.0)
		var h := (26.0 + 18.0 * absf(sin(t * 9.0 + i * 1.7))) * fade
		var w := 12.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - w, 0), Vector2(x + w, 0), Vector2(x + sin(t * 7.0 + i) * 4.0, -h)]), Color(1.0, 0.45, 0.1, 0.85 * fade))
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.5, 0), Vector2(x + w * 0.5, 0), Vector2(x, -h * 0.55)]), Color(1.0, 0.9, 0.35, 0.9 * fade))
