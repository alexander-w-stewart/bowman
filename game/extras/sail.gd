class_name ShipSail
extends ShootableArea
## A ship's sail that arrows tear through (they fly on). After enough holes the
## sail comes down - and with no wind in it the ship stops rocking.

@export var holes_to_drop := 6
var ship: Ship
var holes: Array[Vector2] = []


func on_arrow_hit(arrow: Arrow, point: Vector2) -> void:
	if ship == null or ship.sail_down:
		return
	arrow.pass_through_once = true
	holes.append(to_local(point))
	queue_redraw()
	if holes.size() >= holes_to_drop:
		ship.sail_down = true
		disable()
		var t := ship.create_tween().set_parallel()
		t.tween_property(ship, "roll_deg", 0.0, 2.5)
		t.tween_property(ship, "bob", 0.0, 2.5)
		FloatingText.spawn(get_tree().current_scene, global_position + Vector2(0, -60), "Sail down - calm water!", Color(0.9, 0.95, 1.0), 36)


func _draw() -> void:
	if ship and ship.sail_down:
		return
	for h in holes:
		var pts := PackedVector2Array()
		for i in 8:
			var a := i / 8.0 * TAU
			pts.append(h + Vector2.from_angle(a) * (7.0 + (i % 2) * 4.0))
		draw_colored_polygon(pts, Color(0.55, 0.75, 0.92))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.08, 0.08, 0.1), 1.5)
