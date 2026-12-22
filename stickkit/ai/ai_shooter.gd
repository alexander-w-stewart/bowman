class_name AIShooter
extends Node
## A computer archer. It emits the same signals as AimController, so whatever
## listens to a human's aim can listen to this too.
##
## take_shot() searches angles and powers with Arrow.simulate() (so it accounts
## for gravity and wind and for hills in the way only by luck), adds a random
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
	var best := {"direction": Vector2(facing, -1).normalized(), "power": 1.0, "miss": INF}
	for ai in angle_samples:
		var elev := deg_to_rad(lerpf(min_elevation_deg, max_elevation_deg, float(ai) / maxf(1, angle_samples - 1)))
		var dir := Vector2(cos(elev) * facing, -sin(elev))
		var origin: Vector2 = origin_for.call(dir)
		for pi in power_samples:
			var p := float(pi + 1) / power_samples
			var miss := _closest_approach(origin, dir * lerpf(min_speed, max_speed, p), gravity, wind, target, facing)
			# Prefer flatter, faster shots when two are about as good.
			miss += (elev - deg_to_rad(min_elevation_deg)) * 4.0
			if miss < best.miss:
				best = {"direction": dir, "power": p, "miss": miss}
	return best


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
func take_shot(origin_for: Callable, target: Vector2, min_speed: float, max_speed: float,
		gravity: float, wind: Vector2, facing: int) -> void:
	if _busy:
		return
	_busy = true
	_cancelled = false
	if _last_target == Vector2.INF or _last_target.distance_to(target) > 40.0:
		_error_scale = 1.0
	_last_target = target
	var plan := plan_shot(origin_for, target, min_speed, max_speed, gravity, wind, facing)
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
