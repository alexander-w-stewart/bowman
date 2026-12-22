@tool
class_name Crate
extends RigidBody2D
## A wooden box with real physics. Arrows that hit it push it (a faster arrow
## pushes harder, a bigger box moves less) and stick in it; after
## `hits_to_break` hits it breaks into planks. A box that hits an archer's body
## fast enough hurts them a little.
##
## Solid on layer 1 (world), so arrows and the computer's path check treat it
## like a wall. It also collides with archer bodies (Archer.body_layer).

signal broken(crate: Crate)

enum Style { WOOD, STONE, ICE, BARREL, PLANK, CART, BOOKS, FRUIT, SNOWMAN, POST }

## How it looks (and what its debris looks like).
@export var style := Style.WOOD:
	set(v):
		style = v
		queue_redraw()
## Fixed in place (a wall block, a bridge plank, a prop): arrows don't move
## it, it just takes hits until it breaks.
@export var anchored := false
## Surface friction (low = slides far when hit: a cart on rails).
@export var friction := 0.9:
	set(v):
		friction = v
		if physics_material_override:
			physics_material_override.friction = v
@export var size := Vector2(64, 64):
	set(v):
		size = v
		_rebuild()
## Mass per 64x64 of box.
@export var density := 1.0:
	set(v):
		density = v
		_rebuild()
@export var hits_to_break := 3
## Share of the arrow's momentum (speed x arrow_mass) passed to the box.
@export var arrow_mass := 0.16
## A box moving faster than this (px/s) into an archer hurts them.
@export var hurt_speed := 320.0
@export var max_hurt := 15.0
@export_flags_2d_physics var archer_body_mask := 16

@export_group("Colours")
@export var wood_color := Color(0.74, 0.55, 0.32)
@export var plank_color := Color(0.58, 0.41, 0.22)
@export var edge_color := Color(0.08, 0.08, 0.1)

var hits := 0
var _shape: CollisionShape2D
var _hurt_cooldown := 0.0
var _broken := false
var _prev_velocity := Vector2.ZERO
var _kicker: Node
var _kicker_grace := 0.0
## A snowman whose head was kicked off.
var headless := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | archer_body_mask
	contact_monitor = true
	max_contacts_reported = 4
	var mat := PhysicsMaterial.new()
	mat.friction = friction
	mat.bounce = 0.05
	physics_material_override = mat
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		if anchored:
			freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
			freeze = true
	_rebuild()


func _rebuild() -> void:
	queue_redraw()
	mass = maxf(0.1, density * size.x * size.y / 4096.0)
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect


func _physics_process(delta: float) -> void:
	_hurt_cooldown = maxf(0.0, _hurt_cooldown - delta)
	_kicker_grace = maxf(0.0, _kicker_grace - delta)
	# Contacts are reported after the bounce, so remember the speed before it.
	_prev_velocity = linear_velocity


## Called by Arrow when it hits this box.
func on_arrow_hit(arrow: Arrow, point: Vector2) -> void:
	if _broken:
		return
	if not freeze:
		apply_impulse(arrow.velocity * arrow_mass, point - global_position)
	hits += 1
	queue_redraw()
	if hits >= hits_to_break:
		arrow.stick_on_hit = false  # the box is gone; so is this arrow
		_broken = true
		shatter.call_deferred()


## Called by Archer when its kick lands on this box: a loose box flies off
## (small ones far, heavy ones barely), a fixed block cracks.
func kicked(impulse: Vector2, point: Vector2, _by: Node) -> void:
	if _broken:
		return
	if freeze:
		hits += 1
		queue_redraw()
		if hits >= hits_to_break:
			_broken = true
			shatter.call_deferred()
		return
	if style == Style.SNOWMAN and not headless:
		_pop_head(impulse, _by)
		return
	sleeping = false
	_kicker = _by
	_kicker_grace = 0.4
	# Light boxes get the full kick; heavy ones only as much as a light one.
	apply_impulse(impulse * minf(mass, 1.0), (point - global_position) * 0.3)
	angular_velocity += signf(impulse.x) * randf_range(3.0, 7.0) / maxf(mass, 1.0)


## A kicked snowman loses its head, which rolls off as a Snowball.
func _pop_head(impulse: Vector2, by: Node) -> void:
	headless = true
	var rad := size.x * 0.5
	var head_at := to_global(Vector2(0, -size.y * 0.5 + rad * 0.65))
	var ball := Snowball.new()
	ball.radius = rad * 0.62
	ball.kicker = by
	get_parent().add_child(ball)
	ball.global_position = head_at
	ball.linear_velocity = impulse * 0.9
	ball.angular_velocity = signf(impulse.x) * 8.0
	var old := size.y
	size = Vector2(size.x, size.x * 0.95)
	position.y += (old - size.y) * 0.5
	FloatingText.spawn(get_parent(), head_at + Vector2(0, -30), "HEADS UP!", Color(0.85, 0.95, 1.0), 36)


## Breaks the box into falling planks.
func shatter() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var cols := _debris_colors()
	HitSpark.spawn(parent, global_position, cols[1], 18)
	if style == Style.FRUIT:
		_spill_fruit(parent)
	for i in 5:
		var piece := CratePlank.new()
		piece.length = minf(randf_range(0.5, 0.9) * maxf(size.x, size.y), 80.0)
		if style in [Style.STONE, Style.ICE, Style.SNOWMAN]:
			piece.length *= 0.45
			piece.thickness = piece.length
		piece.color = cols[i % 2]
		piece.edge_color = edge_color
		parent.add_child(piece)
		piece.global_position = global_position + Vector2(randf_range(-0.4, 0.4) * size.x, randf_range(-0.4, 0.4) * size.y)
		piece.rotation = randf() * TAU
		piece.velocity = linear_velocity * 0.4 + Vector2(randf_range(-260, 260), randf_range(-420, -120))
		piece.spin = randf_range(-8, 8)
	broken.emit(self)
	queue_free()


func _debris_colors() -> Array[Color]:
	match style:
		Style.STONE:
			return [Color(0.62, 0.6, 0.56), Color(0.48, 0.46, 0.43)]
		Style.ICE:
			return [Color(0.78, 0.9, 0.98), Color(0.6, 0.8, 0.95)]
		Style.SNOWMAN:
			return [Color(0.96, 0.97, 1.0), Color(0.85, 0.88, 0.95)]
		Style.BOOKS:
			return [Color(0.6, 0.2, 0.2), Color(0.2, 0.35, 0.55)]
		Style.CART:
			return [Color(0.45, 0.45, 0.48), Color(0.3, 0.3, 0.33)]
	return [wood_color, plank_color]


## Fruit crates burst into loose fruit: small slippery balls that roll about.
func _spill_fruit(parent: Node) -> void:
	for i in 6:
		var f := Fruit.new()
		parent.add_child(f)
		parent.move_child(f, get_index())
		f.global_position = global_position + Vector2(randf_range(-0.3, 0.3) * size.x, randf_range(-0.3, 0.1) * size.y)
		f.linear_velocity = Vector2(randf_range(-300, 300), randf_range(-350, -100))


func _on_body_entered(body: Node) -> void:
	if _hurt_cooldown > 0.0 or _broken:
		return
	var archer := body.get_parent() as Archer
	if archer == null or archer.dead:
		return
	if archer == _kicker and _kicker_grace > 0.0:
		return  # just kicked it: it leaves your foot, it does not hit you
	var speed := maxf(linear_velocity.length(), _prev_velocity.length())
	if speed < hurt_speed:
		return
	_hurt_cooldown = 0.6
	var amount := clampf((speed - hurt_speed) / 40.0 + 3.0, 3.0, max_hurt)
	archer.health.damage(roundf(amount), self)


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	match style:
		Style.STONE:
			draw_rect(r, Color(0.62, 0.6, 0.56))
			draw_line(Vector2(r.position.x, 0), Vector2(r.end.x, 0), Color(0.48, 0.46, 0.43), 3.0)
			draw_line(Vector2(0, r.position.y), Vector2(0, 0), Color(0.48, 0.46, 0.43), 3.0)
			_draw_cracks(r)
			draw_rect(r, edge_color, false, 4.0)
			return
		Style.ICE:
			draw_rect(r, Color(0.72, 0.88, 0.98, 0.92))
			draw_line(r.position + Vector2(8, 8), r.position + Vector2(size.x * 0.45, 8), Color(1, 1, 1, 0.8), 4.0)
			_draw_cracks(r)
			draw_rect(r, Color(0.3, 0.5, 0.7), false, 4.0)
			return
		Style.BARREL:
			draw_rect(r.grow_individual(-size.x * 0.06, 0, -size.x * 0.06, 0), wood_color)
			for y in [-0.3, 0.3]:
				draw_line(Vector2(r.position.x, y * size.y), Vector2(r.end.x, y * size.y), Color(0.3, 0.3, 0.32), 5.0)
			draw_rect(r.grow_individual(-size.x * 0.06, 0, -size.x * 0.06, 0), edge_color, false, 4.0)
			return
		Style.PLANK, Style.POST:
			draw_rect(r, wood_color)
			var along := size.x >= size.y
			for t in [0.3, 0.7]:
				if along:
					draw_line(Vector2(r.position.x + size.x * t, r.position.y + 3), Vector2(r.position.x + size.x * t, r.end.y - 3), plank_color, 2.0)
				else:
					draw_line(Vector2(r.position.x + 3, r.position.y + size.y * t), Vector2(r.end.x - 3, r.position.y + size.y * t), plank_color, 2.0)
			if hits > 0:
				draw_line(r.position + size * 0.3, r.position + size * 0.55, edge_color, 2.0)
			draw_rect(r, edge_color, false, 3.0)
			return
		Style.CART:
			var body := Rect2(r.position.x, r.position.y, size.x, size.y * 0.72)
			var pts := PackedVector2Array([body.position, Vector2(body.end.x, body.position.y),
				Vector2(body.end.x - size.x * 0.1, body.end.y), Vector2(body.position.x + size.x * 0.1, body.end.y)])
			draw_colored_polygon(pts, Color(0.45, 0.45, 0.48))
			pts.append(pts[0])
			draw_polyline(pts, edge_color, 4.0)
			draw_rect(Rect2(body.position.x + 6, body.position.y - 8, size.x - 12, 10), Color(0.95, 0.8, 0.2))
			for x in [-0.28, 0.28]:
				draw_circle(Vector2(x * size.x, r.end.y - size.y * 0.16), size.y * 0.16, edge_color)
				draw_circle(Vector2(x * size.x, r.end.y - size.y * 0.16), size.y * 0.09, Color(0.55, 0.55, 0.58))
			return
		Style.BOOKS:
			var n := 4
			for i in n:
				var b := Rect2(r.position.x + 2, r.position.y + i * size.y / n, size.x - 4, size.y / n)
				b = b.grow_individual(-((i * 7) % 9), 0, -((i * 5) % 7), 0)
				draw_rect(b, [Color(0.6, 0.2, 0.2), Color(0.2, 0.35, 0.55), Color(0.25, 0.5, 0.3), Color(0.7, 0.55, 0.2)][i % 4])
				draw_rect(b, edge_color, false, 2.5)
			return
		Style.FRUIT:
			draw_rect(r, wood_color)
			for i in 5:
				draw_circle(Vector2(lerpf(-0.32, 0.32, i / 4.0) * size.x, r.position.y + 4), size.x * 0.11, [Color(0.9, 0.3, 0.2), Color(0.95, 0.6, 0.15), Color(0.5, 0.75, 0.2)][i % 3])
			draw_line(Vector2(r.position.x, 0), Vector2(r.end.x, 0), plank_color, 4.0)
			draw_rect(r, edge_color, false, 4.0)
			return
		Style.SNOWMAN:
			var rad := size.x * 0.5
			draw_circle(Vector2(0, r.end.y - rad * 0.9), rad * 0.9, Color(0.97, 0.98, 1.0))
			draw_circle(Vector2(0, r.end.y - rad * 0.9), rad * 0.9, edge_color, false, 3.0)
			if headless:
				_draw_cracks(r)
				return
			draw_circle(Vector2(0, r.position.y + rad * 0.65), rad * 0.62, Color(0.97, 0.98, 1.0))
			draw_circle(Vector2(0, r.position.y + rad * 0.65), rad * 0.62, edge_color, false, 3.0)
			draw_circle(Vector2(-rad * 0.2, r.position.y + rad * 0.55), 3.0, edge_color)
			draw_circle(Vector2(rad * 0.2, r.position.y + rad * 0.55), 3.0, edge_color)
			draw_colored_polygon(PackedVector2Array([Vector2(0, r.position.y + rad * 0.7), Vector2(rad * 0.45, r.position.y + rad * 0.8), Vector2(0, r.position.y + rad * 0.85)]), Color(0.95, 0.5, 0.1))
			_draw_cracks(r)
			return
	draw_rect(r, wood_color)
	var inset := minf(size.x, size.y) * 0.14
	var inner := r.grow(-inset)
	draw_rect(inner, plank_color, false, 4.0)
	draw_line(inner.position, inner.end, plank_color, 5.0)
	draw_line(Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.position.y), plank_color, 5.0)
	draw_rect(r, edge_color, false, 4.0)


## Cracks that grow with each hit (stone, ice, snow).
func _draw_cracks(r: Rect2) -> void:
	if hits <= 0:
		return
	var c := Vector2(size.x * 0.1, -size.y * 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = get_instance_id()
	for i in hits * 3:
		var a := rng.randf() * TAU
		var p := c
		for k in 3:
			var q := p + Vector2.from_angle(a + rng.randf_range(-0.6, 0.6)) * minf(size.x, size.y) * 0.18
			q = q.clamp(r.position + Vector2(3, 3), r.end - Vector2(3, 3))
			draw_line(p, q, edge_color, 2.0)
			p = q
