@tool
class_name HealthComponent
extends Node
## Hit points for anything that can be hurt. Hurtboxes find the nearest
## HealthComponent among their ancestors' children, so put one next to the body.

signal damaged(amount: float, source: Node)
signal healed(amount: float)
signal changed(hp: float, max_hp: float)
signal died(source: Node)

@export var max_hp := 100.0
@export var invulnerable := false

var hp: float
## The node that dealt the last damage (an Arrow, for example).
var last_source: Node


func _ready() -> void:
	hp = max_hp


func is_dead() -> bool:
	return hp <= 0.0


func damage(amount: float, source: Node = null) -> float:
	if invulnerable or is_dead() or amount <= 0.0:
		return 0.0
	var applied := minf(amount, hp)
	hp -= applied
	last_source = source
	damaged.emit(applied, source)
	changed.emit(hp, max_hp)
	if is_dead():
		died.emit(source)
	return applied


func heal(amount: float) -> void:
	if is_dead():
		return
	var before := hp
	hp = minf(max_hp, hp + amount)
	healed.emit(hp - before)
	changed.emit(hp, max_hp)


func reset() -> void:
	hp = max_hp
	changed.emit(hp, max_hp)
