@tool
class_name Hurtbox
extends Area2D
## A hittable region. Projectiles call take_hit(); the damage is multiplied and
## passed to a HealthComponent. Parent it to a Bone2D so it follows the pose.
## If `health` is empty, the nearest HealthComponent up the tree is used.

signal hit_received(amount: float, source: Node, point: Vector2)

@export var health: HealthComponent
@export var damage_multiplier := 1.0
## Free label for game logic, for example &"head" for headshot bonuses.
@export var part: StringName = &"body"


func _ready() -> void:
	monitoring = false


func get_health() -> HealthComponent:
	if health == null:
		var n: Node = get_parent()
		while n != null and health == null:
			for c in n.get_children():
				if c is HealthComponent:
					health = c
					break
			n = n.get_parent()
	return health


## Applies a hit and returns the damage actually dealt.
func take_hit(base_damage: float, source: Node = null, point: Vector2 = global_position) -> float:
	var amount := base_damage * damage_multiplier
	var h := get_health()
	var applied := h.damage(amount, source) if h else 0.0
	hit_received.emit(applied, source, point)
	return applied
