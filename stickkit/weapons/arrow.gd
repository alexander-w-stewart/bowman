@tool
class_name Arrow
extends Node2D
## A ballistic arrow. Its origin is the arrow's tip; it points along +X.
##
## It moves itself (gravity + wind) and ray-casts every physics frame from the
## old tip to the new one, so it never tunnels through thin targets. On impact it
## damages a Hurtbox (or calls on_arrow_hit(arrow, point) on any collider that has
## it), sticks into what it hit and emits `hit`, then `finished`.

signal hit(target: Node, point: Vector2)
## Emitted once, when the arrow hits something, leaves the world or times out.
signal finished(arrow: Arrow)

## Wind shared by all arrows (px/s², usually only x).
static var world_wind := Vector2.ZERO

@export var damage := 34.0
@export var length := 72.0:
	set(v):
		length = v
		queue_redraw()
@export var shaft_width := 3.5
@export var shaft_color := Color(0.35, 0.22, 0.12)
@export var head_color := Color(0.25, 0.25, 0.28)
@export var fletch_color := Color(0.85, 0.2, 0.2)
## Layers the arrow hits: world, characters, birds by default.
@export_flags_2d_physics var collision_mask := 0b0111
## How strongly world_wind pushes this arrow.
@export var wind_factor := 1.0
@export var lifetime := 10.0
@export var stick_on_hit := true
## Seconds a stuck arrow stays before fading out (0 = forever).
@export var stuck_lifetime := 8.0
## Arrows below this y are removed.
@export var kill_y := 4000.0

var velocity := Vector2.ZERO
var gravity := 980.0
## Who shot it (an Archer, usually).
var shooter: Node
## Collision objects the arrow ignores (the shooter's own hurtboxes).
var exclude: Array[RID] = []
## If set, the first physics frame first checks the line from here to the
## launch point (e.g. from the archer's shoulder), so an arrow loosed with the
## bow poking through a wall hits the wall instead of starting beyond it.
var launch_check_from := Vector2.INF
## After this many seconds in the air the arrow stops ignoring `exclude`, so
## it can come down on its own shooter. INF (default) = ignore them for good.
var exclude_until := INF
var flying := false
## A golden arrow flies dead straight (no gravity, no wind) and is drawn gold.
var golden := false:
	set(v):
		golden = v
		queue_redraw()
## Set by a target's on_arrow_hit() to let the arrow fly on through it (glass,
## a sail, a rubber duck). Cleared after use.
var pass_through_once := false
## What the arrow hit, if anything.
var hit_target: Node
var _age := 0.0
var _done := false


func _ready() -> void:
	add_to_group(&"arrows")
	queue_redraw()


func launch(from_tip: Vector2, initial_velocity: Vector2, gravity_strength: float) -> void:
	global_position = from_tip
	velocity = initial_velocity
	gravity = gravity_strength
	global_rotation = velocity.angle()
	flying = true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_age += delta
	if not flying:
		if stuck_lifetime > 0.0 and _age > stuck_lifetime:
			modulate.a -= delta * 2.0
			if modulate.a <= 0.0:
				queue_free()
		return
	if _age >= exclude_until:
		exclude = []
		exclude_until = INF
	if launch_check_from != Vector2.INF:
		var check := PhysicsRayQueryParameters2D.create(launch_check_from, global_position, collision_mask, exclude)
		check.collide_with_areas = true
		launch_check_from = Vector2.INF
		var blocked := get_world_2d().direct_space_state.intersect_ray(check)
		if not blocked.is_empty():
			global_position = blocked.position
			_impact(blocked.collider, blocked.position)
			return
	if not golden:
		velocity += (Vector2(0, gravity) + world_wind * wind_factor) * delta
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters2D.create(from, to, collision_mask, exclude)
	query.collide_with_areas = true
	query.hit_from_inside = false
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		global_position = to
		global_rotation = velocity.angle()
		if _age > lifetime or global_position.y > kill_y:
			_finish()
			queue_free()
		return
	_impact(result.collider, result.position)


func _impact(collider: Object, point: Vector2) -> void:
	var age := _age
	flying = false
	global_position = point
	global_rotation = velocity.angle()
	hit_target = collider as Node
	_age = 0.0
	if collider is Hurtbox:
		(collider as Hurtbox).take_hit(damage, self, point)
	elif collider and collider.has_method("on_arrow_hit"):
		collider.call("on_arrow_hit", self, point)
	if pass_through_once:
		# The target let us through: carry on, ignoring it from now on.
		pass_through_once = false
		flying = true
		hit_target = null
		_age = age
		if collider is CollisionObject2D:
			exclude.append((collider as CollisionObject2D).get_rid())
		global_position = point + velocity.normalized() * 2.0
		return
	if stick_on_hit and is_instance_valid(hit_target) and hit_target.is_inside_tree():
		# Embed the tip a little and ride along with whatever we hit.
		global_position += velocity.normalized() * 10.0
		reparent.call_deferred(hit_target, true)
	elif not stick_on_hit:
		queue_free.call_deferred()
	hit.emit(hit_target, point)
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit(self)


## Throws a stuck arrow back into flight (an arrow in the ground kicked out).
func relaunch(v: Vector2, by: Node, ignore: Array[RID] = []) -> void:
	if flying or not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if get_parent() != scene:
		reparent(scene, true)
	shooter = by
	exclude = ignore
	exclude_until = INF
	velocity = v
	global_rotation = v.angle()
	hit_target = null
	modulate.a = 1.0
	_age = 0.0
	_done = false
	flying = true


func _draw() -> void:
	if golden:
		StickStroke.arrow(self, Vector2.ZERO, Vector2.RIGHT, length, shaft_width + 1.0, Color(0.95, 0.75, 0.15), Color(1.0, 0.9, 0.4), Color(1.0, 0.85, 0.2))
		return
	StickStroke.arrow(self, Vector2.ZERO, Vector2.RIGHT, length, shaft_width, shaft_color, head_color, fletch_color)


## Predicts a flight path with the same integration the arrow uses.
static func simulate(origin: Vector2, initial_velocity: Vector2, gravity_strength: float,
		wind: Vector2 = Vector2.ZERO, dt: float = 1.0 / 30.0, steps: int = 60) -> PackedVector2Array:
	var pts := PackedVector2Array([origin])
	var p := origin
	var v := initial_velocity
	# Sub-steps of 1/60 s match the arrow's own physics-frame integration.
	var sub := maxi(1, roundi(dt * 60.0))
	var h := dt / sub
	for i in steps:
		for _j in sub:
			v += (Vector2(0, gravity_strength) + wind) * h
			p += v * h
		pts.append(p)
	return pts
