class_name PineCones
extends ShootableArea
## A bunch of pine cones at the end of a branch. Shoot it and they rain down:
## BONK on whoever is below.

var _t := 0.0


func _ready() -> void:
	size = Vector2(56, 44)
	super()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	arrow.pass_through_once = true
	disable()
	var parent := get_parent()
	for i in 3:
		var c := Faller.new()
		c.look = Faller.Look.CONE
		c.damage = 6.0
		c.radius = 9.0
		c.spin = randf_range(-8, 8)
		parent.add_child(c)
		c.global_position = global_position + Vector2((i - 1) * 16.0, 6)
		c.velocity = Vector2(randf_range(-40, 40), randf_range(-80, 0) - i * 60.0)
		c.hit_archer.connect(PineCones._bonk.bind(parent))
	HitSpark.spawn(parent, global_position, Color(0.3, 0.55, 0.25), 10)
	queue_free()


static func _bonk(a: Archer, parent: Node) -> void:
	FloatingText.spawn(parent, a.head_point() + Vector2(0, -30), "BONK!", Color(0.9, 0.75, 0.4), 38)


func _draw() -> void:
	var sway := sin(_t * 1.2) * 2.0
	draw_line(Vector2(-30, -22), Vector2(20, -10), Color(0.42, 0.28, 0.16), 6.0)
	for i in 3:
		var p := Vector2((i - 1) * 16.0 + sway, 4 + (i % 2) * 6.0)
		draw_line(p + Vector2(0, -12), Vector2(p.x * 0.5, -16), Color(0.42, 0.28, 0.16), 2.0)
		var pts := PackedVector2Array([p + Vector2(0, -12), p + Vector2(7, 0), p + Vector2(0, 12), p + Vector2(-7, 0)])
		draw_colored_polygon(pts, Color(0.5, 0.33, 0.17))
		draw_line(p + Vector2(-5, -3), p + Vector2(5, 0), Color(0.35, 0.22, 0.1), 2.0)
		draw_line(p + Vector2(-5, 4), p + Vector2(5, 6), Color(0.35, 0.22, 0.1), 2.0)
