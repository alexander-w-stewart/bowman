class_name GlassPane
extends ShootableArea
## A pane of glass in a window. An arrow shatters it with a tinkle and flies
## on through. Behind a back-wall window there is darkness once it's broken.

## Draw a dark hole once broken (a window in a wall) or nothing (an opening).
@export var dark_when_broken := true

var broken := false


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	if broken:
		return
	arrow.pass_through_once = true
	shatter()


func shatter() -> void:
	broken = true
	disable()
	queue_redraw()
	var parent := get_parent()
	HitSpark.spawn(parent, global_position, Color(0.85, 0.95, 1.0), 18)
	for i in 6:
		var shard := CratePlank.new()
		shard.length = randf_range(8.0, 16.0)
		shard.thickness = shard.length * 0.6
		shard.color = Color(0.8, 0.92, 1.0, 0.9)
		shard.edge_color = Color(0.5, 0.65, 0.8)
		parent.add_child(shard)
		shard.global_position = global_position + Vector2(randf_range(-0.4, 0.4) * size.x, randf_range(-0.4, 0.4) * size.y)
		shard.velocity = Vector2(randf_range(-180, 180), randf_range(-260, 40))
		shard.spin = randf_range(-10, 10)


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	if not broken:
		draw_rect(r, Color(0.8, 0.92, 1.0, 0.35))
		draw_line(r.position + Vector2(size.x * 0.2, size.y * 0.15), r.position + Vector2(size.x * 0.5, size.y * 0.15), Color(1, 1, 1, 0.75), 3.0)
		draw_line(r.position + Vector2(size.x * 0.2, size.y * 0.3), r.position + Vector2(size.x * 0.35, size.y * 0.3), Color(1, 1, 1, 0.6), 2.0)
		return
	if dark_when_broken:
		draw_rect(r, Color(0.13, 0.13, 0.17))
	# Jagged bits left in the frame.
	var glass := Color(0.8, 0.92, 1.0, 0.8)
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var inward := (r.get_center() - c).normalized()
		var side := inward.orthogonal()
		var k := minf(size.x, size.y) * 0.35
		draw_colored_polygon(PackedVector2Array([c, c + (inward + side * 0.6) * k * 0.7, c + (inward - side * 0.6) * k]), glass)
