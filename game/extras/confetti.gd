class_name Confetti
extends Node2D
## A handful of paper bits that flutter down and fade. Purely visual.

const COLORS := [Color(0.95, 0.3, 0.3), Color(0.3, 0.6, 0.95), Color(0.98, 0.85, 0.2), Color(0.4, 0.85, 0.4), Color(0.85, 0.4, 0.9)]

var _bits: Array[Dictionary] = []
var _age := 0.0
var _life := 1.4


static func spawn(parent: Node, at: Vector2, amount := 12, speed := 300.0) -> Confetti:
	var c := Confetti.new()
	c.z_index = 6
	parent.add_child(c)
	c.global_position = at
	for i in amount:
		c._bits.append({"p": Vector2.ZERO, "v": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * speed + Vector2(0, -speed * 0.3),
			"c": COLORS.pick_random(), "a": randf() * TAU, "s": randf_range(-10.0, 10.0)})
	return c


func _process(delta: float) -> void:
	_age += delta
	for b in _bits:
		b.v = b.v * (1.0 - 2.5 * delta) + Vector2(0, 260.0) * delta
		b.p += b.v * delta
		b.a += b.s * delta
	queue_redraw()
	if _age >= _life:
		queue_free()


func _draw() -> void:
	var alpha := clampf((_life - _age) / 0.4, 0.0, 1.0)
	for b in _bits:
		var c: Color = b.c
		c.a = alpha
		draw_set_transform(b.p, b.a)
		draw_rect(Rect2(-4, -2.5, 8, 5), c)
	draw_set_transform(Vector2.ZERO)
