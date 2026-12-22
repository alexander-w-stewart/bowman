class_name ShootableArea
extends Area2D
## Base for small props that arrows hit but nothing stands on (glass, a
## lantern, a chicken, a ghost): an Area2D on layer 3 (value 4), which arrows
## hit and archers and boxes ignore. Override on_arrow_hit(arrow, point); set
## arrow.pass_through_once = true to let the arrow fly on.

@export var size := Vector2(40, 40):
	set(v):
		size = v
		_rebuild()

var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	_rebuild()


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r


## Stops arrows hitting it (after it broke, flew off...).
func disable() -> void:
	if _shape:
		_shape.set_deferred("disabled", true)


## Global rect, for kicks.
func kick_rect() -> Rect2:
	return Rect2(global_position - size * 0.5, size)
