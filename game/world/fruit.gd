class_name Fruit
extends RigidBody2D
## A loose piece of fruit from a burst crate: rolls about, and an archer
## standing on it slips (meta "slippery"). Fades away after a while.

@export var radius := 9.0
@export var lifetime := 14.0

var color := Color(0.9, 0.3, 0.2)
var _age := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	mass = 0.3
	set_meta(&"slippery", true)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.2
	mat.bounce = 0.3
	physics_material_override = mat
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	shape.shape = c
	add_child(shape)
	color = [Color(0.9, 0.3, 0.2), Color(0.95, 0.6, 0.15), Color(0.5, 0.75, 0.2)].pick_random()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > lifetime:
		modulate.a -= delta
		if modulate.a <= 0.0:
			queue_free()


## Arrows knock fruit about and pass on.
func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	apply_central_impulse(arrow.velocity * 0.05)
	arrow.stick_on_hit = false


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius, Color(0.08, 0.08, 0.1), false, 2.5)
	draw_line(Vector2(0, -radius), Vector2(2, -radius - 5), Color(0.3, 0.2, 0.1), 2.0)
