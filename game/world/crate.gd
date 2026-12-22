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


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | archer_body_mask
	contact_monitor = true
	max_contacts_reported = 4
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	mat.bounce = 0.05
	physics_material_override = mat
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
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
	# Contacts are reported after the bounce, so remember the speed before it.
	_prev_velocity = linear_velocity


## Called by Arrow when it hits this box.
func on_arrow_hit(arrow: Arrow, point: Vector2) -> void:
	if _broken:
		return
	apply_impulse(arrow.velocity * arrow_mass, point - global_position)
	hits += 1
	if hits >= hits_to_break:
		arrow.stick_on_hit = false  # the box is gone; so is this arrow
		_broken = true
		shatter.call_deferred()


## Breaks the box into falling planks.
func shatter() -> void:
	var parent := get_parent()
	if parent == null:
		return
	HitSpark.spawn(parent, global_position, plank_color, 18)
	for i in 5:
		var piece := CratePlank.new()
		piece.length = randf_range(0.5, 0.9) * maxf(size.x, size.y)
		piece.color = wood_color if i % 2 == 0 else plank_color
		piece.edge_color = edge_color
		parent.add_child(piece)
		piece.global_position = global_position + Vector2(randf_range(-0.4, 0.4) * size.x, randf_range(-0.4, 0.4) * size.y)
		piece.rotation = randf() * TAU
		piece.velocity = linear_velocity * 0.4 + Vector2(randf_range(-260, 260), randf_range(-420, -120))
		piece.spin = randf_range(-8, 8)
	broken.emit(self)
	queue_free()


func _on_body_entered(body: Node) -> void:
	if _hurt_cooldown > 0.0 or _broken:
		return
	var archer := body.get_parent() as Archer
	if archer == null or archer.dead:
		return
	var speed := maxf(linear_velocity.length(), _prev_velocity.length())
	if speed < hurt_speed:
		return
	_hurt_cooldown = 0.6
	var amount := clampf((speed - hurt_speed) / 40.0 + 3.0, 3.0, max_hurt)
	archer.health.damage(roundf(amount), self)


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	draw_rect(r, wood_color)
	var inset := minf(size.x, size.y) * 0.14
	var inner := r.grow(-inset)
	draw_rect(inner, plank_color, false, 4.0)
	draw_line(inner.position, inner.end, plank_color, 5.0)
	draw_line(Vector2(inner.position.x, inner.end.y), Vector2(inner.end.x, inner.position.y), plank_color, 5.0)
	draw_rect(r, edge_color, false, 4.0)
