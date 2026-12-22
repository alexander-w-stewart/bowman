class_name CratePlank
extends Node2D
## A loose plank from a broken Crate: flies, spins, falls and fades out.
## Purely visual (no collision).

@export var length := 48.0
@export var thickness := 10.0
@export var color := Color(0.74, 0.55, 0.32)
@export var edge_color := Color(0.08, 0.08, 0.1)
@export var gravity := 1400.0
@export var lifetime := 1.1

var velocity := Vector2.ZERO
var spin := 0.0
var _age := 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	velocity.y += gravity * delta
	position += velocity * delta
	rotation += spin * delta
	modulate.a = clampf(1.0 - (_age - lifetime * 0.5) / (lifetime * 0.5), 0.0, 1.0)
	if _age >= lifetime:
		queue_free()


func _draw() -> void:
	var r := Rect2(-length * 0.5, -thickness * 0.5, length, thickness)
	draw_rect(r, color)
	draw_rect(r, edge_color, false, 3.0)
