@tool
class_name Archer
extends Node2D
## A stick figure with a bow, ready to play: a human (AimController) or the
## computer (AIShooter) aims, the arms follow by IK, the bow draws and fires.
##
## The game decides when it may shoot with set_active(), and asks an AI archer
## to shoot with ai_take_shot(). Everything visual is editable on the child
## StickFigure and Bow; the exports here are shortcuts for the common ones.

signal fired(arrow: Arrow)
## The arrow landed, hit something or left the world.
signal arrow_finished(arrow: Arrow)
signal damaged(amount: float, source: Node)
signal died
## A kick connected with `target` (an Archer or a physics body).
signal kicked(target: Node)
## The archer started a taunt (down tapped twice).
signal taunted

enum Controller { HUMAN, AI, NONE }

@export var control: Controller = Controller.HUMAN:
	set(v):
		control = v
		_sync_control()
@export_enum("Left:-1", "Right:1") var facing: int = 1:
	set(v):
		facing = -1 if v < 0 else 1
		if figure:
			figure.facing = facing
@export var body_color := Color(0.08, 0.08, 0.1):
	set(v):
		body_color = v
		if figure:
			figure.line_color = v
@export var team_color := Color(0.85, 0.2, 0.2):
	set(v):
		team_color = v
		if figure:
			figure.accent_color = v

@export_group("Shooting")
## Seconds after a shot before the next arrow is nocked.
@export var reload_time := 0.35
## Distance from shoulder to the bow grip when aiming.
@export var arm_reach := 48.0
## Where the bow points while not aiming (degrees below horizontal).
@export var rest_angle_deg := 55.0
## Rest angle while crouching (flatter, so the arrow clears the ground).
@export var crouch_rest_angle_deg := 25.0
## Draw the predicted arrow path while a human aims.
@export var show_trajectory := false
## How quickly the arms follow the aim (higher = snappier).
@export var aim_follow_speed := 18.0
## Seconds of drawing needed to reach full power; the bow animation pulls back
## over this time, however fast the player drags.
@export_range(0.0, 3.0) var full_draw_time := 0.6
## Power of an instant draw-and-release, as a fraction of the aimed power.
## Rises to 1.0 over full_draw_time, on the same curve as the bow animation.
@export_range(0.0, 1.0) var quick_draw_power := 0.3

@export_group("Moving")
## A human archer may walk (A/D, left stick) while active and not drawing.
@export var can_move := true
## Walking speed in pixels per second.
@export var walk_speed := 230.0
## Walking backwards (away from where the archer faces) is this much slower.
@export_range(0.1, 1.0) var backpedal_factor := 0.7
## Sprinting (Shift or clicking the left stick) multiplies walk_speed by this.
## No sprinting while the bow is drawn.
@export_range(1.0, 3.0) var sprint_factor := 1.7
## A human archer may crouch (S, down, left stick down): lower and harder to
## hit, creeping at this fraction of walk_speed.
@export var can_crouch := true
@export_range(0.0, 1.0) var crouch_walk_factor := 0.35
## Crouching while sprinting forward slides: it starts at slide_boost x the
## sprint speed and slows by slide_friction (px/s^2) down to crouch-walk speed.
@export var can_slide := true
@export_range(0.5, 2.0) var slide_boost := 1.1
@export var slide_friction := 700.0
## Optional ground to follow: any node with height_at(global_x) -> global_y,
## e.g. Bowman's Ground. Without one the archer walks on a flat line.
@export var ground: Node
## Take-off speed of a jump (pixels per second). 0 = no jumping.
@export var jump_speed := 620.0
## Gravity on the archer while in the air.
@export var jump_gravity := 1900.0
## Walking speed while the bow is drawn, as a fraction of walk_speed.
@export_range(0.0, 1.0) var aim_walk_factor := 0.6
## While walking, the bow sways up and down by up to this many degrees, and the
## shot leaves along the swayed direction: time your release.
@export_range(0.0, 20.0) var walk_sway_deg := 5.0
## Extra random angle error (degrees) for a shot loosed while walking.
@export_range(0.0, 20.0) var walk_spread_deg := 2.0
## Random power error (fraction) for a shot loosed while walking.
@export_range(0.0, 0.5) var walk_power_spread := 0.06

@export_group("World collision")
## Stand on, bump into and fall off solid things on world_mask (boxes, ledges),
## found by ray and shape queries. Off: walk on `ground` only.
@export var collide_with_world := false
@export_flags_2d_physics var world_mask := 1
## If set, the archer gets a body on these layers that physics objects (e.g.
## boxes) collide with and rest against. Not on the arrows' mask.
@export_flags_2d_physics var body_layer := 0
## Body size in figure units (scaled with the archer).
@export var body_width := 34.0
@export var stand_height := 155.0
@export var crouch_height := 100.0
@export var slide_height := 72.0
## Small ledges up to this height (figure units) are stepped over.
@export var step_height := 8.0
## Climb ladders: any node in the "ladders" group with ladder_rect() -> Rect2
## (global; top = where you step off, bottom = the floor). Up (W, up, stick up)
## climbs, down climbs down - also from the top. Jump lets go.
@export var can_climb := true
@export var climb_speed := 220.0
## How far beside a ladder (px, global) you can still grab it.
@export var ladder_grab_margin := 24.0
## Floors (with world collision) can change how the archer moves, by meta on
## the collider: "slippery" (bool: ice, walk speed changes slowly, at
## ice_accel px/s^2), "bounce" (float: a trampoline, launches the archer up at
## that speed). A collider with carry_velocity() -> Vector2 (a moving platform,
## a rocking ship) carries the archer standing on it.
@export var ice_accel := 320.0
## How fast a knockback's sideways speed dies away in the air (px/s^2).
@export var knockback_drag := 500.0

@export_group("Kicking")
## Kick with the right mouse button or RB (MoveInput.consume_kick()).
@export var can_kick := true
## Damage to an archer hit by a kick.
@export var kick_damage := 10.0
## Throw given to a kicked archer (x is away from the kicker).
@export var kick_knockback := Vector2(520, -320)
## Impulse given to a loose physics body (a box flies off at about this / its mass).
@export var kick_impulse := 950.0
## How far in front of the hip the kick reaches (unscaled).
@export var kick_reach := 82.0
@export var kick_time := 0.34
@export var kick_cooldown := 0.5
## Physics layers a kick can push (loose boxes and the like).
@export_flags_2d_physics var kick_mask := 1

@export_group("Taunting")
## Tap down twice quickly (standing still) to taunt: a little dance. You can't
## move or shoot while it plays.
@export var can_taunt := true
@export var taunt_tap_window := 0.3
@export var taunt_time := 1.0

var figure: StickFigure
var bow: Bow
var aim: AimController
var ai: AIShooter
var health: HealthComponent
var preview: TrajectoryPreview
var move: MoveInput
## Global x range the archer may walk in (set by the game, e.g. per turn).
var move_min_x := -INF
var move_max_x := INF
var walking := false
var sprinting := false
var crouching := false
var sliding := false
var _slide_speed := 0.0
var _slide_dir := 1.0
var airborne := false
var _vy := 0.0
var _base_y := NAN
var _anim_state := &"idle"
## 0 = standing still, 1 = walking at full speed (smoothed). Scales the sway.
var walk_blend := 0.0
var _sway_time := 0.0
var climbing := false
var _ladder := Rect2()
var _ladder_node: Node
## The collider under the archer's feet (world collision only), or null.
var floor_body: Object
## Horizontal speed (px/s) on slippery floors and during knockback.
var _vx := 0.0
var _knockback := false
var _body: AnimatableBody2D
var _body_shape: CollisionShape2D

var active := false
var dead := false
var ik_enabled := true
var _aiming := false
var _target_dir := Vector2.RIGHT
var _cur_dir := Vector2.RIGHT
var _target_draw := 0.0
var _reload_left := 0.0
var _power := 0.0
var _draw_time := 0.0
## Time since the kick started (-1 = not kicking).
var _kick_t := -1.0
var _kick_hit_done := false
var _kick_cool := 0.0
var _ai_kick_wait := 0.0
var taunting := false
var _taunt_id := 0
var _down_was := false
var _down_tap_at := -10.0


func _ready() -> void:
	add_to_group(&"archers")
	figure = $StickFigure
	bow = $Bow
	aim = $AimController
	ai = $AIShooter
	health = $Health
	preview = $TrajectoryPreview
	move = $MoveInput
	figure.facing = facing
	figure.line_color = body_color
	figure.accent_color = team_color
	if Engine.is_editor_hint():
		return
	_cur_dir = _rest_dir()
	_target_dir = _cur_dir
	aim.anchor = self
	for src in [aim, ai]:
		src.aim_started.connect(_on_aim_started)
		src.aim_changed.connect(_on_aim_changed)
		src.aim_released.connect(_on_aim_released)
		src.aim_cancelled.connect(_on_aim_cancelled)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_sync_control()
	if body_layer != 0:
		_make_body()


## Turns on world collision and gives the archer a body on `layer` (see the
## World collision exports) at run time.
func enable_world_collision(layer: int) -> void:
	collide_with_world = true
	body_layer = layer
	if _body:
		_body.collision_layer = layer
	else:
		_make_body()


func _make_body() -> void:
	if _body:
		return
	_body = AnimatableBody2D.new()
	_body.name = "Body"
	_body.collision_layer = body_layer
	_body.collision_mask = 0
	_body_shape = CollisionShape2D.new()
	_body_shape.shape = CapsuleShape2D.new()
	_body.add_child(_body_shape)
	add_child(_body)
	_update_body()


func _body_height() -> float:
	if sliding:
		return slide_height
	return crouch_height if crouching else stand_height


func _update_body() -> void:
	if _body == null:
		return
	var cap := _body_shape.shape as CapsuleShape2D
	var h := _body_height()
	cap.radius = body_width * 0.5
	cap.height = maxf(h, body_width)
	# Archer scale applies to the body too (it is a child).
	_body.position = Vector2(0, -h * 0.5)


func _world_excludes() -> Array[RID]:
	return [_body.get_rid()] if _body else []


## True if the archer's body (feet at `feet`) would overlap something solid.
func _blocked_at(feet: Vector2) -> bool:
	var sc := _scale()
	var h := (_body_height() - step_height) * sc
	var rect := RectangleShape2D.new()
	rect.size = Vector2(body_width * sc, h)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = rect
	q.transform = Transform2D(0.0, feet - Vector2(0, step_height * sc + h * 0.5))
	q.collision_mask = world_mask
	q.exclude = _world_excludes()
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


var _surface_hit: Object


## Highest solid surface under the archer's feet (global y), or INF.
## Also remembers its collider in _surface_hit.
func _surface_below(feet: Vector2) -> float:
	_surface_hit = null
	var sc := _scale()
	var space := get_world_2d().direct_space_state
	var best := INF
	for dx in [-0.4, 0.0, 0.4]:
		var x: float = feet.x + dx * body_width * sc
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, feet.y - step_height * sc - 2.0), Vector2(x, feet.y + 4000.0), world_mask, _world_excludes())
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and (hit.position as Vector2).y < best:
			best = (hit.position as Vector2).y
			_surface_hit = hit.collider
	return best


## Moves to global x `gx` unless a solid thing is in the way. Returns true if it moved.
func _move_x(gx: float) -> bool:
	if is_equal_approx(gx, global_position.x):
		return false
	if collide_with_world and _blocked_at(Vector2(gx, global_position.y)):
		return false
	global_position.x = gx
	return true


func _sync_control() -> void:
	if aim and not Engine.is_editor_hint():
		aim.enabled = active and control == Controller.HUMAN and not dead


## Allows or forbids shooting (for turns, pauses, game over).
func set_active(value: bool) -> void:
	active = value
	if not value:
		if ai:
			ai.cancel()
		_aiming = false
		_target_draw = 0.0
	_sync_control()


## Which devices control this (human) archer, for local multiplayer:
## keyboard & mouse on or off, and a joypad device id (-1 = any connected
## joypad, -2 = none). Covers aiming, walking and jumping.
func set_input_devices(keyboard_mouse: bool, joypad: int) -> void:
	aim.use_mouse = keyboard_mouse
	move.use_keyboard = keyboard_mouse
	move.use_arrow_keys = keyboard_mouse
	aim.use_joypad = joypad != -2
	move.use_joypad = joypad != -2
	aim.joypad_device = maxi(joypad, -1)
	move.joypad_device = maxi(joypad, -1)


## True when the bow is loaded and the archer may shoot.
func can_shoot() -> bool:
	return active and not dead and _reload_left <= 0.0


## Asks the AI to shoot at a global position (only if control is AI).
func ai_take_shot(target: Vector2, alt_targets: Array = []) -> void:
	if control != Controller.AI or dead:
		return
	ai.take_shot(launch_point, target, bow.min_speed, bow.max_speed, bow.gravity, Arrow.world_wind, facing, alt_targets)


## Where an arrow's tip starts for a given aim direction.
func launch_point(direction: Vector2) -> Vector2:
	return figure.bone_origin(&"UpperArmFront") + direction.normalized() * (arm_reach + 18.0) * _scale()


## The middle of the head.
func head_point() -> Vector2:
	return figure.bone_origin(&"Head").lerp(figure.bone_tip(&"Head"), 0.5)


## A good point to aim at on this archer (the chest).
func aim_point() -> Vector2:
	return figure.bone_origin(&"Spine").lerp(figure.bone_tip(&"Spine"), 0.6)


func hurtbox_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for hb in find_children("*", "Hurtbox", true, false):
		rids.append((hb as Hurtbox).get_rid())
	return rids


func play_celebrate() -> void:
	set_active(false)
	walking = false
	_anim_state = &"celebrate"
	figure.anim.speed_scale = 1.0
	ik_enabled = false
	bow.nocked = false
	figure.play(&"celebrate")


func _scale() -> float:
	return absf(global_scale.y)


func _rest_dir() -> Vector2:
	var a := deg_to_rad(crouch_rest_angle_deg if crouching else rest_angle_deg)
	return Vector2(cos(a) * facing, sin(a))


func _on_aim_started() -> void:
	if not active or dead or taunting:
		return
	_aiming = true
	_draw_time = 0.0


## How far the current draw has got, 0..1 (1 after full_draw_time).
func draw_charge() -> float:
	if full_draw_time <= 0.0:
		return 1.0
	return clampf(_draw_time / full_draw_time, 0.0, 1.0)


## How far the bow string has come back, 0..1. Drives both the bow animation
## and the power, so a half-drawn bow shoots like one.
func draw_progress() -> float:
	return smoothstep(0.0, 1.0, draw_charge())


## The power a shot would leave with now, for an aimed power: a quick draw is
## a little weaker.
func effective_power(power: float) -> float:
	return power * lerpf(quick_draw_power, 1.0, draw_progress())


func _on_aim_changed(direction: Vector2, power: float) -> void:
	if not _aiming:
		return
	_target_dir = direction.normalized()
	_power = power


func _on_aim_released(direction: Vector2, power: float) -> void:
	_aiming = false
	_target_draw = 0.0
	if not active or dead or taunting or _reload_left > 0.0:
		return
	power = effective_power(power)
	if walk_blend > 0.01:
		# Shooting on the move: leave along the swayed bow, plus a little luck.
		var off := _sway_angle() + deg_to_rad(randf_range(-walk_spread_deg, walk_spread_deg)) * walk_blend
		direction = direction.normalized().rotated(off)
		power = clampf(power * (1.0 + randf_range(-walk_power_spread, walk_power_spread) * walk_blend), 0.0, 1.0)
	_cur_dir = direction.normalized()
	_update_pose()
	var arrow := bow.fire(direction, power, launch_point(direction), self, hurtbox_rids(),
			figure.bone_origin(&"UpperArmFront"))
	if arrow == null:
		return
	arrow.finished.connect(func(a: Arrow) -> void: arrow_finished.emit(a))
	_reload_left = reload_time
	bow.nocked = false
	fired.emit(arrow)


func _on_aim_cancelled() -> void:
	_aiming = false
	_target_draw = 0.0


func _on_damaged(amount: float, source: Node) -> void:
	if not health.is_dead():
		figure.play(&"hit")
		figure.anim.queue(_anim_state if _anim_state in LOCOMOTION else &"idle")
	damaged.emit(amount, source)


func _on_died(_source: Node) -> void:
	dead = true
	walking = false
	_anim_state = &"die"
	figure.anim.speed_scale = 1.0
	set_active(false)
	ik_enabled = false
	preview.clear_path()
	figure.play(&"die", 0.05)
	died.emit()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0 and not dead:
			bow.nocked = true
	if _aiming:
		_draw_time += delta
		# The string comes back over full_draw_time, up to the aimed power.
		# The bow shows exactly the power the shot would leave with.
		_target_draw = effective_power(_power)
	else:
		_target_dir = _rest_dir()
	var k := 1.0 - exp(-aim_follow_speed * delta)
	_cur_dir = Vector2.from_angle(lerp_angle(_cur_dir.angle(), _target_dir.angle(), k))
	bow.draw_amount = lerpf(bow.draw_amount, _target_draw if _aiming else 0.0, minf(1.0, k * 1.5))
	_update_walk(delta)
	_update_kick(delta)
	_update_body()
	_update_pose()
	if _aiming and show_trajectory and control == Controller.HUMAN and _power > 0.02:
		preview.show_path(launch_point(_cur_dir), _cur_dir * bow.speed_for(effective_power(_power)), bow.gravity, Arrow.world_wind)
	else:
		preview.clear_path()


## Sets the x range the archer may walk in, in global coordinates.
func set_move_range(min_x: float, max_x: float) -> void:
	move_min_x = min_x
	move_max_x = max_x


## Ladder under the archer's feet (global rect), or an empty Rect2. Sets
## _ladder_node to the ladder found.
func _ladder_at(feet: Vector2) -> Rect2:
	for n in get_tree().get_nodes_in_group(&"ladders"):
		if not n.has_method(&"ladder_rect"):
			continue
		var r: Rect2 = n.call(&"ladder_rect")
		if feet.x >= r.position.x - ladder_grab_margin and feet.x <= r.end.x + ladder_grab_margin \
				and feet.y >= r.position.y - 8.0 and feet.y <= r.end.y + 8.0:
			_ladder_node = n
			return r
	return Rect2()


## Grabs, climbs and leaves ladders. Returns true while climbing (the rest of
## the movement is skipped then).
func _update_climb(delta: float, can_control: bool) -> bool:
	var v := move.get_vertical() if can_control and can_climb else 0
	if not climbing:
		if v == 0 or sliding:
			return false
		var r := _ladder_at(global_position)
		if not r.has_area():
			return false
		var y := global_position.y
		# Up from below the top, or down from the top.
		if (v < 0 and y > r.position.y + 4.0) or (v > 0 and not airborne and absf(y - r.position.y) < 14.0):
			climbing = true
			_ladder = r
			airborne = false
			_vy = 0.0
			_vx = 0.0
			_knockback = false
			crouching = false
		else:
			return false
	if not can_control:
		climbing = false
		return false
	if move.consume_jump():
		# Let go with a small hop.
		climbing = false
		airborne = true
		_vy = -jump_speed * 0.5 * _scale()
		return false
	if is_instance_valid(_ladder_node):
		_ladder = _ladder_node.call(&"ladder_rect")  # it may move (a ship, a rolling ladder)
	# Rolling ladders: left/right pushes the ladder along its rail.
	var hx := move.get_axis()
	if absf(hx) > 0.3 and is_instance_valid(_ladder_node) and _ladder_node.has_method(&"slide") \
			and _ladder_node.call(&"can_slide"):
		var before: float = (_ladder_node as Node2D).global_position.x
		_ladder_node.call(&"slide", signf(hx) * float(_ladder_node.get(&"roll_speed")) * delta)
		var moved: float = (_ladder_node as Node2D).global_position.x - before
		global_position.x += moved
		_ladder = _ladder_node.call(&"ladder_rect")
	var center := _ladder.get_center().x
	global_position.x = move_toward(global_position.x, center, 400.0 * delta)
	global_position.y += v * climb_speed * _scale() * delta
	walking = false
	sprinting = false
	crouching = false
	if global_position.y <= _ladder.position.y:
		global_position.y = _ladder.position.y  # at the top: step off
		climbing = false
		if collide_with_world:
			_step_off_ladder()
	elif global_position.y >= _ladder.end.y:
		global_position.y = _ladder.end.y  # at the bottom
		climbing = false
	walk_blend = move_toward(walk_blend, 1.0, delta * 4.0)  # no steady aim on a ladder
	_sway_time += delta * TAU * 1.6
	if _anim_state in LOCOMOTION:
		if _anim_state != &"climb":
			_anim_state = &"climb"
			figure.play(&"climb", 0.1)
		figure.anim.speed_scale = float(absi(v))
	if not climbing and _anim_state == &"climb":
		figure.anim.speed_scale = 1.0
		_anim_state = &"idle"
		figure.play(&"idle", 0.12)
	return climbing


## At the top of a ladder with nothing underfoot: steps sideways onto the
## nearest floor at that height (e.g. a platform beside the ladder).
func _step_off_ladder() -> void:
	var y := global_position.y
	if absf(_surface_below(global_position) - y) < step_height * _scale() + 4.0:
		return
	var reach := _ladder.size.x * 0.5 + body_width * _scale()
	for d in [1.0, -1.0, 2.0, -2.0]:
		var x: float = _ladder.get_center().x + d * reach * 0.75
		var at := Vector2(x, y)
		if absf(_surface_below(at) - y) < step_height * _scale() + 4.0 and not _blocked_at(at):
			global_position.x = x
			return


## Throws the archer: an explosion, a wave. `v` in px/s (scaled already).
func knockback(v: Vector2) -> void:
	if dead:
		return
	climbing = false
	crouching = false
	sliding = false
	airborne = true
	_knockback = true
	_vy = minf(v.y, -200.0)
	_vx = v.x


## Throws the archer through the air at `v` (px/s, already scaled), keeping
## that speed until landing (a cannon, a seesaw). See also knockback().
func launch(v: Vector2) -> void:
	if dead:
		return
	climbing = false
	crouching = false
	sliding = false
	airborne = true
	_knockback = false
	_vy = v.y
	_vx = v.x


## A short dance (`seconds` long): no moving or shooting meanwhile.
func taunt(seconds := 1.0) -> void:
	if dead or climbing or airborne:
		return
	_aiming = false
	_target_draw = 0.0
	if ai:
		ai.cancel()
	taunting = true
	crouching = false
	sliding = false
	walking = false
	_taunt_id += 1
	var id := _taunt_id
	_anim_state = &"taunt"
	figure.anim.speed_scale = 1.6
	ik_enabled = false
	figure.play(&"celebrate", 0.08)
	taunted.emit()
	await get_tree().create_timer(seconds, false).timeout
	if id != _taunt_id or dead or not is_inside_tree():
		return
	taunting = false
	ik_enabled = true
	_anim_state = &"idle"
	figure.anim.speed_scale = 1.0
	figure.play(&"idle", 0.15)


## True while a kick is playing.
func is_kicking() -> bool:
	return _kick_t >= 0.0


## Starts a kick if allowed (not on a ladder, sliding, dead or cooling down).
## Returns true if it started.
func kick() -> bool:
	if not can_kick or dead or not active or taunting or climbing or sliding or _kick_t >= 0.0 or _kick_cool > 0.0:
		return false
	_kick_t = 0.0
	_kick_hit_done = false
	_kick_cool = kick_cooldown
	return true


## 0 = foot at rest, 1 = leg fully out. Chamber, snap out, hold, pull back.
const _KICK_CHAMBER := 0.27
const _KICK_OUT := 0.45
const _KICK_HOLD := 0.65


func _update_kick(delta: float) -> void:
	_kick_cool = maxf(0.0, _kick_cool - delta)
	if control == Controller.HUMAN and can_move and active and not dead and move.consume_kick():
		kick()
	elif control == Controller.AI:
		_ai_kick(delta)
	if _kick_t < 0.0:
		return
	if dead or climbing:
		_kick_t = -1.0
		return
	_kick_t += delta
	if not _kick_hit_done and _kick_t >= kick_time * _KICK_OUT * 0.9:
		_kick_hit_done = true
		_kick_hit()
	if _kick_t >= kick_time:
		_kick_t = -1.0


## The computer kicks whoever comes within reach in front of it.
func _ai_kick(delta: float) -> void:
	_ai_kick_wait -= delta
	if not active or dead or _ai_kick_wait > 0.0:
		return
	_ai_kick_wait = randf_range(0.15, 0.35)
	for n in get_tree().get_nodes_in_group(&"archers"):
		var other := n as Archer
		if other == null or other == self or other.dead:
			continue
		var dx := (other.global_position.x - global_position.x) * facing
		if dx > 0.0 and dx < (kick_reach + 10.0) * _scale() and absf(other.global_position.y - global_position.y) < 80.0 * _scale():
			kick()
			return


## Where the kicking foot is aimed at full stretch (global).
func kick_point() -> Vector2:
	var hip := figure.bone_origin(&"ThighFront")
	var sc := _scale()
	return hip + Vector2(facing * kick_reach * sc, (6.0 if crouching else -4.0) * sc)


## The kick lands: hurt and throw archers in front, push loose bodies, crack
## fixed blocks.
func _kick_hit() -> void:
	var sc := _scale()
	var hip := figure.bone_origin(&"ThighFront")
	var near_x := global_position.x + facing * body_width * 0.3 * sc
	var far_x := hip.x + facing * (kick_reach + 16.0) * sc
	var top := hip.y - 34.0 * sc
	var bottom := global_position.y - 2.0 * sc
	var zone := Rect2(Vector2(minf(near_x, far_x), top), Vector2(absf(far_x - near_x), bottom - top))
	var space := get_world_2d().direct_space_state
	var hit_any := false
	# Archers: by their standing box, so it works with or without world collision.
	for n in get_tree().get_nodes_in_group(&"archers"):
		var other := n as Archer
		if other == null or other == self or other.dead:
			continue
		var osc := other._scale()
		var w := other.body_width * osc
		var box := Rect2(other.global_position + Vector2(-w * 0.5, -other._body_height() * osc), Vector2(w, other._body_height() * osc))
		if not zone.intersects(box) or _kick_blocked(hip, other.global_position + Vector2(0, -60.0 * osc)):
			continue
		other.health.damage(kick_damage, self)
		other.knockback(Vector2(facing * kick_knockback.x, kick_knockback.y) * osc)
		HitSpark.spawn(get_parent(), Vector2(clampf(kick_point().x, box.position.x, box.end.x), kick_point().y), Color(1, 1, 1), 10)
		kicked.emit(other)
		hit_any = true
	# Loose things and blocks.
	var shape := RectangleShape2D.new()
	shape.size = zone.size
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, zone.get_center())
	q.collision_mask = kick_mask
	q.exclude = _world_excludes()
	var seen := {}
	for hit in space.intersect_shape(q, 16):
		var c: Object = hit.collider
		if c == null or seen.has(c):
			continue
		seen[c] = true
		var dir := Vector2(facing, -0.6).normalized()
		if c.has_method(&"kicked"):
			c.call(&"kicked", dir * kick_impulse, kick_point(), self)
		elif c is RigidBody2D and not (c as RigidBody2D).freeze:
			(c as RigidBody2D).apply_central_impulse(dir * kick_impulse * minf((c as RigidBody2D).mass, 1.0))
		else:
			continue
		kicked.emit(c as Node)
		hit_any = true
	# Props that want kicking without being bodies (doors, cannons, chickens).
	for n in get_tree().get_nodes_in_group(&"kick_targets"):
		if n.has_method(&"kick_rect") and zone.intersects(n.call(&"kick_rect")):
			n.call(&"kicked", Vector2(facing, -0.6).normalized() * kick_impulse, kick_point(), self)
			kicked.emit(n)
			hit_any = true
	# Arrows stuck in the floor fly back out.
	for n in get_tree().get_nodes_in_group(&"arrows"):
		var arr := n as Arrow
		if arr == null or arr.flying or not (arr.hit_target is StaticBody2D):
			continue
		var mid := arr.global_position - Vector2.from_angle(arr.global_rotation) * arr.length * 0.5
		if zone.grow(10.0 * sc).has_point(mid):
			arr.damage = 8.0
			arr.relaunch(Vector2(facing * 900.0, -420.0) * sc, self, hurtbox_rids())
			hit_any = true
	if hit_any:
		for cam in get_tree().get_nodes_in_group(&"shake_camera"):
			cam.call(&"shake", 0.25)


## True if a wall (not a loose body) is between the hip and the target.
func _kick_blocked(from: Vector2, to: Vector2) -> bool:
	if not collide_with_world:
		return false
	var q := PhysicsRayQueryParameters2D.create(from, to, world_mask, _world_excludes())
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and not (hit.collider is RigidBody2D)


## How far out the kicking leg is now (0..1) and how high the knee is lifted.
func _kick_extension() -> Vector2:
	var u := _kick_t / kick_time
	if u < _KICK_CHAMBER:
		var k := smoothstep(0.0, 1.0, u / _KICK_CHAMBER)
		return Vector2(0.0, k)  # knee comes up
	if u < _KICK_OUT:
		return Vector2(smoothstep(0.0, 1.0, (u - _KICK_CHAMBER) / (_KICK_OUT - _KICK_CHAMBER)), 1.0)
	if u < _KICK_HOLD:
		return Vector2(1.0, 1.0)
	var back := 1.0 - smoothstep(0.0, 1.0, (u - _KICK_HOLD) / (1.0 - _KICK_HOLD))
	return Vector2(back, back)


func _pose_kick() -> void:
	var e := _kick_extension()
	var sc := _scale()
	var hip := figure.bone_origin(&"ThighFront")
	var rest := figure.bone_tip(&"ShinFront")
	var chamber := hip + Vector2(facing * 22.0 * sc, 40.0 * sc)
	var foot := rest.lerp(chamber, e.y if e.x <= 0.0 else 1.0).lerp(kick_point(), e.x)
	figure.solve_two_bone_ik(&"ThighFront", &"ShinFront", foot, -1.0)


func _floor_meta(key: StringName, default: Variant) -> Variant:
	if floor_body == null or not is_instance_valid(floor_body):
		return default
	if floor_body.has_meta(key):
		return floor_body.get_meta(key)
	return default


func _update_walk(delta: float) -> void:
	var can_climb_now := can_move and active and not dead and control == Controller.HUMAN
	if _update_climb(delta, can_climb_now):
		return
	var x := 0.0
	var sprint := false
	var can_control := can_move and active and not dead and control == Controller.HUMAN and not taunting
	if can_control and can_taunt:
		var down := move.is_crouching()
		if down and not _down_was:
			var now := Time.get_ticks_msec() / 1000.0
			if now - _down_tap_at < taunt_tap_window and not airborne and not walking:
				_down_tap_at = -10.0
				taunt(taunt_time)
				can_control = false
			else:
				_down_tap_at = now
		_down_was = down
	if can_control:
		x = move.get_axis()
		crouching = can_crouch and not airborne and move.is_crouching()
		if crouching and not sliding and can_slide and sprinting and signf(x) == float(facing):
			# Sprint into a crouch: slide.
			sliding = true
			_slide_dir = signf(x)
			_slide_speed = walk_speed * sprint_factor * slide_boost
		if sliding:
			crouching = true
		if crouching:
			x *= crouch_walk_factor
		elif _aiming:
			x *= aim_walk_factor
		else:
			sprint = move.is_sprinting()
	else:
		crouching = false
		sliding = false
	if not airborne:
		_base_y = global_position.y if ground == null else NAN
		if can_control and jump_speed > 0.0 and move.consume_jump():
			airborne = true
			crouching = false
			sliding = false
			_vy = -jump_speed * _scale()
			# Leap off a moving platform with its speed.
			if floor_body and is_instance_valid(floor_body) and floor_body.has_method(&"carry_velocity"):
				var cv: Vector2 = floor_body.call(&"carry_velocity", global_position)
				_vx = cv.x
				_vy += minf(cv.y, 0.0)
	var moving := absf(x) > 0.05
	if sliding:
		var gx := clampf(global_position.x + _slide_dir * _slide_speed * _scale() * delta, move_min_x, move_max_x)
		moving = _move_x(gx)
		_slide_speed -= slide_friction * delta
		if not moving or _slide_speed <= walk_speed * crouch_walk_factor:
			sliding = false
		x = _slide_dir  # for accuracy: a slide counts as moving flat out
	elif _knockback or (not airborne and _floor_meta(&"slippery", false)) or (airborne and absf(_vx) > 1.0):
		# Momentum: knocked back, on ice, or jumping off ice.
		var want := 0.0
		if moving:
			want = signf(x) * walk_speed * absf(x) * _scale() * (backpedal_factor if signf(x) != float(facing) else 1.0) * (sprint_factor if sprint else 1.0)
		if _knockback:
			_vx = move_toward(_vx, 0.0, knockback_drag * _scale() * delta)
		elif not airborne:
			_vx = move_toward(_vx, want, ice_accel * _scale() * delta)
		var gx := clampf(global_position.x + _vx * delta, move_min_x, move_max_x)
		if not _move_x(gx):
			_vx = 0.0
		moving = moving or absf(_vx) > 20.0
	elif moving:
		var speed := walk_speed * absf(x) * _scale()
		if signf(x) != float(facing):
			speed *= backpedal_factor
		if sprint:
			speed *= sprint_factor
		var gx := clampf(global_position.x + signf(x) * speed * delta, move_min_x, move_max_x)
		moving = _move_x(gx)
	var floor_y := _floor_y()
	floor_body = _surface_hit if collide_with_world else null
	if not airborne and floor_body and is_instance_valid(floor_body) and floor_body.has_method(&"carry_velocity"):
		# Ride a moving platform.
		var cv: Vector2 = floor_body.call(&"carry_velocity", global_position)
		if collide_with_world:
			_move_x(global_position.x + cv.x * delta)
		floor_y = _floor_y()
	if collide_with_world and not airborne and floor_y > global_position.y + 6.0 * _scale():
		# Walked off a box, or the box under us went away: fall.
		airborne = true
		_vy = 0.0
		crouching = false
		sliding = false
	if airborne:
		# Exact for constant gravity, so the jump is the same at any frame rate.
		var g := jump_gravity * _scale()
		var old_y := global_position.y
		global_position.y += _vy * delta + 0.5 * g * delta * delta
		_vy += g * delta
		if collide_with_world and _vy < 0.0 and _blocked_at(global_position):
			global_position.y = old_y  # bumped the head
			_vy = 0.0
		if _vy > 0.0 and global_position.y >= floor_y:
			global_position.y = floor_y
			airborne = false
			_vy = 0.0
			_knockback = false
			floor_body = _surface_hit if collide_with_world else null
			if not _floor_meta(&"slippery", false):
				_vx = 0.0
	var bounce: float = _floor_meta(&"bounce", 0.0) if not airborne else 0.0
	# Holding down soaks up the bounce, so you can stand on it.
	if bounce > 0.0 and not (can_control and move.is_crouching()):
		# A trampoline: up we go.
		airborne = true
		crouching = false
		sliding = false
		_vy = -bounce * _scale()
		if floor_body.has_method(&"bounced"):
			floor_body.call(&"bounced", self)
	elif not airborne and (moving or collide_with_world):
		global_position.y = floor_y
	if moving and not airborne and not sliding:
		# Play the walk cycle backwards when backpedalling.
		var cycle := maxf(0.5, absf(x) / maxf(crouch_walk_factor, 0.01)) if crouching else maxf(0.5, absf(x))
		figure.anim.speed_scale = (1.0 if signf(x) == float(facing) else -1.0) * cycle \
				* (sprint_factor if sprint else 1.0)
	walking = moving and not airborne
	sprinting = walking and sprint
	# Accuracy: in the air counts as moving flat out.
	var blend_target := 1.0 if airborne else (absf(x) if moving else 0.0)
	walk_blend = move_toward(walk_blend, blend_target, delta * (4.0 if blend_target > walk_blend else 2.5))
	_sway_time += delta * TAU * 1.6
	if _anim_state in LOCOMOTION:
		var want := _locomotion_anim()
		if want != _anim_state:
			_anim_state = want
			if want != &"walk" and want != &"crouch_walk":
				figure.anim.speed_scale = 1.0
			figure.play(want, 0.05 if want == &"slide" else (0.08 if want == &"jump" else 0.12))


const LOCOMOTION := [&"idle", &"walk", &"jump", &"crouch", &"crouch_walk", &"slide", &"climb"]


func _locomotion_anim() -> StringName:
	if airborne:
		return &"jump"
	if sliding:
		return &"slide"
	if crouching:
		return &"crouch_walk" if walking else &"crouch"
	return &"walk" if walking else &"idle"


func _floor_y() -> float:
	if collide_with_world:
		var surface := _surface_below(global_position)
		if surface < INF:
			return surface + 2.0
	if ground and ground.has_method(&"height_at"):
		return ground.height_at(global_position.x) + 2.0
	return global_position.y if is_nan(_base_y) else _base_y


## Current bow sway from walking, in radians (0 when standing still).
func _sway_angle() -> float:
	return sin(_sway_time) * deg_to_rad(walk_sway_deg) * walk_blend


func _update_pose() -> void:
	if ik_enabled:
		var dir := _cur_dir.rotated(_sway_angle()) if _aiming else _cur_dir
		var shoulder := figure.bone_origin(&"UpperArmFront")
		var grip := shoulder + dir * arm_reach * _scale()
		figure.solve_two_bone_ik(&"UpperArmFront", &"ForearmFront", grip, 1.0)
		var hand := figure.bone_tip(&"ForearmFront")
		bow.global_position = hand
		bow.global_rotation = dir.angle()
		figure.solve_two_bone_ik(&"UpperArmBack", &"ForearmBack", bow.nock_global(), -1.0)
		if _kick_t >= 0.0:
			_pose_kick()
	else:
		bow.global_position = figure.bone_tip(&"ForearmFront")
		var along := figure.bone_tip(&"ForearmFront") - figure.bone_origin(&"ForearmFront")
		bow.global_rotation = along.angle()
