@tool
class_name WaterTower
extends Node2D
## A wooden water tower on two legs. Each leg is a breakable post (a Crate,
## added by build()); shoot one through and the tank topples that way,
## releasing a Wave that sweeps along the ground toward that side.
## Origin = ground between the legs.

signal toppled(direction: int)

@export var leg_height := 330.0
@export var leg_spread := 150.0
@export var tank_size := Vector2(240, 190)
@export var leg_hits := 3
@export var wood_color := Color(0.6, 0.42, 0.24)
@export var band_color := Color(0.3, 0.3, 0.33)
@export var edge_color := Color(0.08, 0.08, 0.1)

var tank: BrickPallet
var legs: Array[Crate] = []
var _done := false


## Adds the legs and tank as siblings in `parent` (so they are real bodies).
func build(parent: Node, before: Node) -> void:
	for s in [-1, 1]:
		var leg := Crate.new()
		leg.style = Crate.Style.POST
		leg.anchored = true
		leg.size = Vector2(34, leg_height)
		leg.hits_to_break = leg_hits
		leg.name = "TowerLeg%s" % ("L" if s < 0 else "R")
		parent.add_child(leg)
		parent.move_child(leg, before.get_index())
		# Archers walk past the legs (they stand behind them); arrows, which
		# also hit layer 3, still break them.
		leg.collision_layer = 4
		leg.global_position = global_position + Vector2(s * leg_spread * 0.5, -leg_height * 0.5)
		leg.broken.connect(func(_c: Crate) -> void: _topple(s))
		legs.append(leg)
	tank = BrickPallet.new()
	tank.name = "Tank"
	tank.size = tank_size
	tank.look = BrickPallet.Look.NONE
	tank.min_crush = 50.0
	tank.smash_speed = 99999.0
	tank.set_meta(&"water_tank", true)
	parent.add_child(tank)
	parent.move_child(tank, before.get_index())
	tank.global_position = global_position + Vector2(0, -leg_height - tank_size.y * 0.5)
	tank.draw.connect(_draw_tank)


func _topple(dir: int) -> void:
	if _done or tank == null:
		return
	_done = true
	queue_redraw()
	for leg in legs:
		if is_instance_valid(leg) and not leg.is_queued_for_deletion():
			leg.shatter.call_deferred()
	tank.drop()
	tank.angular_velocity = dir * 1.6
	tank.apply_central_impulse(Vector2(dir * 300.0, 0) * tank.mass)
	var wave := Wave.new()
	wave.direction = dir
	get_parent().add_child(wave)
	wave.global_position = global_position + Vector2(dir * 120.0, 0)
	toppled.emit(dir)


func _draw_tank() -> void:
	var r := Rect2(-tank.size * 0.5, tank.size)
	tank.draw_rect(r, wood_color)
	var x := r.position.x + 24.0
	while x < r.end.x:
		tank.draw_line(Vector2(x, r.position.y + 4), Vector2(x, r.end.y - 4), wood_color.darkened(0.15), 2.0)
		x += 24.0
	for t in [0.18, 0.5, 0.82]:
		tank.draw_line(Vector2(r.position.x, r.position.y + r.size.y * t), Vector2(r.end.x, r.position.y + r.size.y * t), band_color, 6.0)
	var roof := PackedVector2Array([Vector2(r.position.x - 14, r.position.y), Vector2(0, r.position.y - 60), Vector2(r.end.x + 14, r.position.y)])
	tank.draw_colored_polygon(roof, Color(0.45, 0.3, 0.2))
	roof.append(roof[0])
	tank.draw_polyline(roof, edge_color, 4.0)
	tank.draw_rect(r, edge_color, false, 4.0)
	tank.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.position.y + r.size.y * 0.42), "WATER", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, Color(0.95, 0.92, 0.85))


func _draw() -> void:
	# Cross braces between the legs (they go when the tank falls).
	if _done:
		return
	var a := Vector2(-leg_spread * 0.5, 0)
	var b := Vector2(leg_spread * 0.5, 0)
	for y in [-leg_height * 0.3, -leg_height * 0.7]:
		draw_line(a + Vector2(0, y + 60), b + Vector2(0, y - 60), edge_color, 6.0)
		draw_line(b + Vector2(0, y + 60), a + Vector2(0, y - 60), edge_color, 6.0)
