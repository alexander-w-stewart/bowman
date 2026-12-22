class_name Portcullis
extends StaticBody2D
## An iron gate hanging above a castle doorway on a chain (a CraneRope with
## this as its load). Shoot the chain and it slams down: it hurts whoever is
## under it and shuts the way through. Arrows fly between the bars: it is on
## its own layer (`gate_layer`), which archers who should bump into it add to
## their world_mask. Origin = bottom middle when down (on the floor).

@export var width := 40.0
@export var height := 180.0
## How far up it hangs before it drops.
@export var raised := 190.0
@export_flags_2d_physics var gate_layer := 64
@export var damage := 25.0

var lowered := false
var _falling := false
var _vy := 0.0
var _floor_y := 0.0
var _shape: CollisionShape2D
var _hurt := {}


func _ready() -> void:
	collision_layer = gate_layer
	collision_mask = 0
	_floor_y = position.y
	position.y = _floor_y - raised
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, height)
	_shape.shape = r
	_shape.position = Vector2(0, -height * 0.5)
	_shape.disabled = true
	add_child(_shape)


func drop() -> void:
	if lowered or _falling:
		return
	_falling = true


func _physics_process(delta: float) -> void:
	if not _falling:
		return
	_vy += 2600.0 * delta
	position.y += _vy * delta
	var me := Rect2(global_position + Vector2(-width * 0.5, -height), Vector2(width, height))
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a and not a.dead and not _hurt.has(a) and Faller.archer_box(a).intersects(me):
			_hurt[a] = true
			a.health.damage(damage, self)
			a.knockback(Vector2(signf(a.global_position.x - global_position.x + 0.01) * 450.0, -250.0))
	if position.y >= _floor_y:
		position.y = _floor_y
		_falling = false
		lowered = true
		_shape.set_deferred("disabled", false)
		HitSpark.spawn(get_parent(), global_position, Color(0.6, 0.55, 0.5), 16)
		for cam in get_tree().get_nodes_in_group(&"shake_camera"):
			cam.call(&"shake", 0.35)
	queue_redraw()


func _draw() -> void:
	var iron := Color(0.22, 0.22, 0.25)
	var edge := Color(0.08, 0.08, 0.1)
	var x := -width * 0.5
	while x <= width * 0.5 + 0.1:
		draw_line(Vector2(x, -height), Vector2(x, 0), iron, 5.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, -2), Vector2(x + 4, -2), Vector2(x, 10)]), iron)
		x += width / 3.0
	for t in [0.12, 0.45, 0.78]:
		draw_line(Vector2(-width * 0.5 - 3, -height * t), Vector2(width * 0.5 + 3, -height * t), iron, 6.0)
	draw_rect(Rect2(-width * 0.5 - 4, -height - 6, width + 8, 8), edge)
