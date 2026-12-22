class_name LibraryGhost
extends ShootableArea
## A shy ghost haunting the library. Every so often a book flies off a shelf
## by itself, and the ghost shows for a few seconds nearby. Shoot it while
## you can see it: it vanishes and you get 10 HP back.

## Global points (shelf tops) where things happen.
var spots: Array[Vector2] = []
var _wait := 0.0
var _show := 0.0
var _t := 0.0


func _ready() -> void:
	size = Vector2(60, 80)
	super()
	z_index = 6
	disable()
	visible = false
	_wait = randf_range(12.0, 20.0)


func _process(delta: float) -> void:
	_t += delta
	if _show > 0.0:
		_show -= delta
		position.y += sin(_t * 3.0) * 0.4
		modulate.a = clampf(minf(_show, 3.0 - _show) * 2.5, 0.0, 0.75)
		queue_redraw()
		if _show <= 0.0:
			_vanish()
		return
	_wait -= delta
	if _wait <= 0.0 and not spots.is_empty():
		_wait = randf_range(20.0, 35.0)
		_haunt(spots.pick_random())


func _haunt(at: Vector2) -> void:
	var parent := get_parent()
	var book := Faller.new()
	book.look = Faller.Look.BOOK
	book.color = [Color(0.6, 0.2, 0.2), Color(0.2, 0.35, 0.55), Color(0.25, 0.5, 0.3)].pick_random()
	book.damage = 5.0
	book.radius = 10.0
	book.spin = randf_range(6, 10)
	parent.add_child(book)
	book.global_position = at + Vector2(0, -20)
	book.velocity = Vector2(randf_range(-420, 420), randf_range(-520, -300))
	global_position = at + Vector2(randf_range(-80, 80), -120)
	visible = true
	_show = 3.0
	if _shape:
		_shape.set_deferred("disabled", false)


func _vanish() -> void:
	_show = 0.0
	visible = false
	disable()


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	if _show <= 0.0:
		return
	arrow.pass_through_once = true
	var shooter := arrow.shooter as Archer
	if shooter and not shooter.dead:
		shooter.health.heal(10.0)
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -50), "BOO!  +10", Color(0.6, 1.0, 0.7), 44)
	HitSpark.spawn(get_parent(), global_position, Color(0.9, 0.95, 1.0), 24)
	_vanish()


func _draw() -> void:
	var body := Color(0.92, 0.95, 1.0)
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + i / 12.0 * PI
		pts.append(Vector2(cos(a) * 26.0, -10.0 + sin(a) * 26.0))
	for i in 7:
		var x := lerpf(26.0, -26.0, i / 6.0)
		pts.append(Vector2(x, 34.0 + (6.0 if i % 2 else -2.0) + sin(_t * 6.0 + i) * 3.0))
	draw_colored_polygon(pts, body)
	draw_circle(Vector2(-9, -14), 5.0, Color(0.1, 0.1, 0.15))
	draw_circle(Vector2(9, -14), 5.0, Color(0.1, 0.1, 0.15))
	draw_circle(Vector2(0, 4), 6.0 + sin(_t * 4.0), Color(0.1, 0.1, 0.15))
