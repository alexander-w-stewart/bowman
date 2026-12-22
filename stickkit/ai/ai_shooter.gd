class_name AIShooter
extends Node
## A computer archer. It emits the same signals as AimController, so whatever
## listens to a human's aim can listen to this too.
##
## take_shot() searches angles and powers (accounting for gravity and wind),
## then, with avoid_obstacles, ray-casts the best candidates' paths and picks
## the best one nothing solid blocks (e.g. out of a window), adds a random
## error, then "draws" the bow over `draw_time` and releases. Each new shot at
## the same target shrinks the error by `error_decay`, as if it learns.

signal aim_started
signal aim_changed(direction: Vector2, power: float)
signal aim_released(direction: Vector2, power: float)
signal aim_cancelled

@export_group("Skill")
## Random aim error in degrees (+/-).
@export var error_deg := 6.0
## Random power error (+/-, power is 0..1).
@export var error_power := 0.07
## Error multiplier applied after each shot at the same target (1 = never improves).
@export_range(0.1, 1.0) var error_decay := 0.8
## The error never drops below this share of the starting error.
@export_range(0.0, 1.0) var min_error_share := 0.25

@export_group("Timing")
@export var think_time := 0.9
@export var draw_time := 0.9

@export_group("Search")
## Lowest and highest launch angles tried, in degrees above the horizontal.
@export var min_elevation_deg := -10.0
@export var max_elevation_deg := 80.0
@export var angle_samples := 46
@export var power_samples := 24
## Check candidate paths against solid things (obstacle_mask) and skip blocked ones.
@export var avoid_obstacles := true
@export_flags_2d_physics var obstacle_mask := 1
## How many of the best candidates to check before giving up and taking the best.
@export var max_path_checks := 80
## A plan counts as a hit ("clear") only if it passes this close to the target.
@export var hit_tolerance := 15.0

var _error_scale := 1.0
var _last_target := Vector2.INF
var _busy := false
var _cancelled := false


func set_difficulty(level: int) -> void:
	match level:
		0:
			error_deg = 9.0; error_power = 0.12; error_decay = 0.9; think_time = 1.2
		1:
			error_deg = 5.0; error_power = 0.07; error_decay = 0.8; think_time = 0.9
		_:
			error_deg = 2.5; error_power = 0.035; error_decay = 0.65; think_time = 0.6


func is_busy() -> bool:
	return _busy


func cancel() -> void:
	if _busy:
		_cancelled = true


## Best direction and power to hit `target`. `origin_for` is a Callable(direction) -> Vector2
## giving the arrow's launch point for a direction. `facing` is 1 (right) or -1 (left).
func plan_shot(origin_for: Callable, target: Vector2, min_speed: float, max_speed: float,
		gravity: float, wind: Vector2, facing: int) -> Dictionary:
	var candidates: Array[Dictionary] = []
	for ai in angle_samples:
		var elev := deg_to_rad(lerpf(min_elevation_deg, max_elevation_deg, float(ai) / maxf(1, angle_samples - 1)))
		var dir := Vector2(cos(elev) * facing, -sin(elev))
		var origin: Vector2 = origin_for.call(dir)
		for pi in power_samples:
			var p := float(pi + 1) / power_samples
			var vel := dir * lerpf(min_speed, max_speed, p)
			var miss := _closest_approach(origin, vel, gravity, wind, target, facing)
			# Prefer flatter, faster shots when two are about as good.
			miss += (elev - deg_to_rad(min_elevation_deg)) * 4.0
			candidates.append({"direction": dir, "power": p, "miss": miss, "origin": origin, "velocity": vel})
	if candidates.is_empty():
		return {"direction": Vector2(facing, -1).normalized(), "power": 1.0, "miss": INF}
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.miss < b.miss)
	if avoid_obstacles and is_inside_tree():
		for i in mini(max_path_checks, candidates.size()):
			var c := candidates[i]
			if _path_clear(c.origin, c.velocity, gravity, wind, target, facing):
				c["clear"] = c.miss <= hit_tolerance
				return c
	candidates[0]["clear"] = not avoid_obstacles
	return candidates[0]


## True if nothing on obstacle_mask is in the way before the arrow passes closest to target.
func _path_clear(origin: Vector2, vel: Vector2, gravity: float, wind: Vector2, target: Vector2, facing: int) -> bool:
	var space := get_viewport().world_2d.direct_space_state
	var h := 1.0 / 60.0
	var p := origin
	var v := vel
	var best := INF
	for i in 600:
		v += (Vector2(0, gravity) + wind) * h
		var q := p + v * h
		var d := Geometry2D.get_closest_point_to_segment(target, p, q).distance_to(target)
		var query := PhysicsRayQueryParameters2D.create(p, q, obstacle_mask)
		if not space.intersect_ray(query).is_empty():
			return false
		if d > best + 1.0:
			return true  # moving away from the target again: got there unblocked
		best = minf(best, d)
		p = q
		if p.y > target.y + 400.0 or (p.x - target.x) * facing > 300.0:
			break
	return true


func _closest_approach(origin: Vector2, vel: Vector2, gravity: float, wind: Vector2, target: Vector2, facing: int) -> float:
	# Same integration as Arrow (one step per 1/60 s physics frame), with early exits.
	var h := 1.0 / 60.0
	var p := origin
	var v := vel
	var best := INF
	for i in 600:
		v += (Vector2(0, gravity) + wind) * h
		var q := p + v * h
		best = minf(best, Geometry2D.get_closest_point_to_segment(target, p, q).distance_to(target))
		p = q
		if p.y > target.y + 400.0 or (p.x - target.x) * facing > 300.0:
			break
	return best


## Plans, draws and releases a shot. Emits aim_* signals along the way.
## alt_targets are tried in order when no clear path to `target` is found
## (e.g. the head when the chest is behind a wall).
func take_shot(origin_for: Callable, target: Vector2, min_speed: float, max_speed: float,
		gravity: float, wind: Vector2, facing: int, alt_targets: Array = []) -> void:
	if _busy:
		return
	_busy = true
	_cancelled = false
	if _last_target == Vector2.INF or _last_target.distance_to(target) > 40.0:
		_error_scale = 1.0
	_last_target = target
	var plan := plan_shot(origin_for, target, min_speed, max_speed, gravity, wind, facing)
	for alt: Vector2 in alt_targets:
		if plan.get("clear", true):
			break
		var other := plan_shot(origin_for, alt, min_speed, max_speed, gravity, wind, facing)
		if other.get("clear", false):
			plan = other
	var dir: Vector2 = (plan.direction as Vector2).rotated(deg_to_rad(randf_range(-1, 1) * error_deg * _error_scale))
	var power := clampf(plan.power + randf_range(-1, 1) * error_power * _error_scale, 0.05, 1.0)
	_error_scale = maxf(_error_scale * error_decay, min_error_share)

	await get_tree().create_timer(think_time, false).timeout
	if _check_cancel():
		return
	aim_started.emit()
	var t := 0.0
	var start_dir := Vector2(facing, 0.6).normalized()
	while t < draw_time:
		await get_tree().process_frame
		if _check_cancel():
			return
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var k := clampf(t / draw_time, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - k, 3.0)
		aim_changed.emit(start_dir.slerp(dir, eased).normalized(), power * eased)
	await get_tree().create_timer(0.15, false).timeout
	if _check_cancel():
		return
	_busy = false
	aim_released.emit(dir, power)


func _check_cancel() -> bool:
	if _cancelled or not is_inside_tree():
		_busy = false
		_cancelled = false
		aim_cancelled.emit()
		return true
	return false
