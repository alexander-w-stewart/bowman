@tool
class_name Bow
extends Node2D
## A drawable bow. Its origin is the grip; it aims along local +X.
## Set `draw_amount` (0..1) to pull the string, then call fire().

signal fired(arrow: Arrow)

@export var arrow_scene: PackedScene
## Where fired arrows are added (empty = the current scene).
@export var projectile_parent: Node

@export_group("Ballistics")
@export var min_speed := 450.0
@export var max_speed := 2000.0
@export var gravity := 980.0

@export_group("Look")
## Half the bow's height, grip to tip.
@export var limb_length := 46.0:
	set(v):
		limb_length = v
		queue_redraw()
## How far the grip bulges forward.
@export var bulge := 12.0:
	set(v):
		bulge = v
		queue_redraw()
## String pull at full draw, in pixels.
@export var max_draw_px := 34.0
@export var wood_color := Color(0.45, 0.27, 0.12):
	set(v):
		wood_color = v
		queue_redraw()
@export var string_color := Color(0.95, 0.95, 0.9):
	set(v):
		string_color = v
		queue_redraw()
@export var wood_width := 5.0
@export var string_width := 1.5
## Draw an arrow on the string.
@export var nocked := true:
	set(v):
		nocked = v
		queue_redraw()
@export_range(0.0, 1.0) var draw_amount := 0.0:
	set(v):
		draw_amount = clampf(v, 0.0, 1.0)
		queue_redraw()

var _preview_arrow: Arrow


func _tip_x() -> float:
	return -6.0 - draw_amount * 10.0


## Local position of the nock (where the string holds the arrow).
func nock_local() -> Vector2:
	return Vector2(_tip_x() - draw_amount * max_draw_px, 0.0)


func nock_global() -> Vector2:
	return to_global(nock_local())


func speed_for(power: float) -> float:
	return lerpf(min_speed, max_speed, clampf(power, 0.0, 1.0))


## Spawns an arrow with its tip at `tip_global` flying along `direction`.
## safe_from: optional point the arrow checks a clear line from (see Arrow.launch_check_from).
func fire(direction: Vector2, power: float, tip_global: Vector2, shooter: Node = null, exclude: Array[RID] = [],
		safe_from: Vector2 = Vector2.INF) -> Arrow:
	if arrow_scene == null:
		push_warning("Bow has no arrow_scene")
		return null
	var arrow := arrow_scene.instantiate() as Arrow
	var parent := projectile_parent if projectile_parent else get_tree().current_scene
	parent.add_child(arrow)
	arrow.shooter = shooter
	arrow.exclude = exclude
	arrow.launch_check_from = safe_from
	arrow.launch(tip_global, direction.normalized() * speed_for(power), gravity)
	draw_amount = 0.0
	fired.emit(arrow)
	return arrow


func _draw() -> void:
	var tx := _tip_x()
	var ty := limb_length - draw_amount * 6.0
	var top := Vector2(tx, -ty)
	var bottom := Vector2(tx, ty)
	var ctrl_x := 2.0 * (bulge + draw_amount * 4.0) - tx
	var nock := nock_local()
	# String first, so the wood sits on top of it.
	draw_line(top, nock, string_color, string_width, true)
	draw_line(nock, bottom, string_color, string_width, true)
	if nocked:
		StickStroke.arrow(self, nock + Vector2(72.0, 0), Vector2.RIGHT, 72.0, 3.5,
			Color(0.35, 0.22, 0.12), Color(0.25, 0.25, 0.28), Color(0.85, 0.2, 0.2))
	StickStroke.polyline(self, StickStroke.bezier(top, Vector2(ctrl_x, 0), bottom, 14), wood_width, wood_color)
