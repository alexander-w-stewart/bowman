class_name Snowball
extends RigidBody2D
## A snowman's head, kicked off: it rolls away across the ice (low friction)
## and hurts whoever it runs into fast enough. Melts after a while.

@export var radius := 20.0
@export var hurt_speed := 220.0
@export var max_hurt := 15.0

var kicker: Node
var _grace := 0.4
var _cool := 0.0
var _age := 0.0
var _prev_v := Vector2.ZERO


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 16
	mass = 0.6
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	shape.shape = c
	add_child(shape)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.08
	mat.bounce = 0.25
	physics_material_override = mat
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_age += delta
	_grace = maxf(0.0, _grace - delta)
	_cool = maxf(0.0, _cool - delta)
	_prev_v = linear_velocity
	if _age > 14.0:
		modulate.a -= delta
		if modulate.a <= 0.0:
			queue_free()


func _on_body_entered(body: Node) -> void:
	var a := body.get_parent() as Archer
	if a == null or a.dead or _cool > 0.0 or (a == kicker and _grace > 0.0):
		return
	var speed := maxf(linear_velocity.length(), _prev_v.length())
	if speed < hurt_speed:
		return
	_cool = 0.6
	a.health.damage(roundf(clampf((speed - hurt_speed) / 40.0 + 4.0, 4.0, max_hurt)), self)
	HitSpark.spawn(get_parent(), global_position, Color(1, 1, 1), 14)


## Called by Archer when kicked again.
func kicked(impulse: Vector2, _point: Vector2, by: Node) -> void:
	kicker = by
	_grace = 0.4
	apply_central_impulse(impulse * mass)


func _draw() -> void:
	var edge := Color(0.08, 0.08, 0.1)
	draw_circle(Vector2.ZERO, radius, Color(0.97, 0.98, 1.0))
	draw_circle(Vector2.ZERO, radius, edge, false, 3.0)
	draw_circle(Vector2(-radius * 0.32, -radius * 0.15), 3.0, edge)
	draw_circle(Vector2(radius * 0.32, -radius * 0.15), 3.0, edge)
	draw_colored_polygon(PackedVector2Array([Vector2(0, radius * 0.05), Vector2(radius * 0.75, radius * 0.18), Vector2(0, radius * 0.3)]), Color(0.95, 0.5, 0.1))
