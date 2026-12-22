class_name MoveInput
extends Node
## Movement input with no InputMap needed: A/D (and the arrow keys) or the
## left stick / d-pad to walk, Space or the A button to jump.
## Read get_axis() each frame: -1 = left, 1 = right, 0 = no input.
## consume_jump() returns true once per jump press; consume_kick() once per
## kick press (right mouse button or RB).
## is_sprinting(): Shift or the left-stick click. Held by default; with
## sprint_toggle a press turns sprint on until pressed again or you stop moving.
## is_crouching(): S, the down arrow, d-pad down, or the left stick pushed down
## within crouch_cone_deg of straight down (held). Pushing the stick down and a
## little sideways crouches and creeps.

@export var enabled := true
@export var use_keyboard := true
@export var use_arrow_keys := true
@export var use_joypad := true
## Which controller to read (-1 = any connected one).
@export var joypad_device := -1
## Stick values below this count as zero.
@export_range(0.0, 0.9) var deadzone := 0.25
@export var jump_key: Key = KEY_SPACE
@export var jump_button: JoyButton = JOY_BUTTON_A
## A jump pressed this many seconds before landing still happens on landing.
@export var jump_buffer_time := 0.12
@export var sprint_key: Key = KEY_SHIFT
@export var sprint_button: JoyButton = JOY_BUTTON_LEFT_STICK
## false: sprint while the key / button is held. true: a press turns sprint on
## until it is pressed again or movement stops.
@export var sprint_toggle := false
@export var crouch_key: Key = KEY_S
## Up, for climbing ladders: this key, the up arrow, d-pad up or the left stick
## pushed up (within 60 degrees of straight up, at least crouch_stick_min).
@export var up_key: Key = KEY_W
## Width of the cone around straight down in which the left stick crouches.
## Wider is easier to trigger, but diagonal walking may crouch by accident.
@export_range(10.0, 170.0) var crouch_cone_deg := 90.0
## How far the stick must be pushed (0..1) to crouch.
@export_range(0.1, 1.0) var crouch_stick_min := 0.5
## Kick: this mouse button (with use_keyboard, the keyboard & mouse player) or
## this joypad button. consume_kick() returns true once per press.
@export var kick_mouse_button: MouseButton = MOUSE_BUTTON_RIGHT
@export var kick_button: JoyButton = JOY_BUTTON_RIGHT_SHOULDER
@export var kick_buffer_time := 0.1

var _jump_was_down := false
var _jump_buffer := 0.0
var _kick_was_down := false
var _kick_buffer := 0.0
var _sprint_was_down := false
var _sprint_on := false
var _sprint_moved := false
var _crouch_stick := false


func _ready() -> void:
	# Keep watching the button while paused, so the press that closes a menu
	# does not count as a jump afterwards.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_jump_was_down = _jump_down()
	_kick_was_down = _kick_down()


func _process(delta: float) -> void:
	var kd := _kick_down()
	if kd and not _kick_was_down and enabled and not get_tree().paused:
		_kick_buffer = kick_buffer_time
	elif _kick_buffer > 0.0 and not get_tree().paused:
		_kick_buffer -= delta
	_kick_was_down = kd
	var down := _jump_down()
	if down and not _jump_was_down and enabled and not get_tree().paused:
		_jump_buffer = jump_buffer_time
	elif _jump_buffer > 0.0 and not get_tree().paused:
		_jump_buffer -= delta
	_jump_was_down = down
	var sd := _sprint_down()
	if sprint_toggle:
		if not get_tree().paused:
			if sd and not _sprint_was_down and enabled:
				_sprint_on = not _sprint_on
				_sprint_moved = false
			# Stopping after a run ends the sprint (pressing it while standing
			# still keeps it ready for when you start moving).
			var moving := not is_zero_approx(get_axis())
			if _sprint_on and moving:
				_sprint_moved = true
			elif _sprint_on and _sprint_moved:
				_sprint_on = false
	else:
		_sprint_on = false
	_sprint_was_down = sd
	# Once crouching with the stick, it may drift 8 degrees outside the cone.
	_crouch_stick = _stick_in_crouch_cone(8.0 if _crouch_stick else 0.0)


## Vertical intent for climbing: -1 = up, 1 = down (the crouch input), 0 = none.
func get_vertical() -> int:
	if not enabled:
		return 0
	if _up_down():
		return -1
	return 1 if is_crouching() else 0


func _up_down() -> bool:
	if use_keyboard and Input.is_physical_key_pressed(up_key):
		return true
	if use_arrow_keys and Input.is_physical_key_pressed(KEY_UP):
		return true
	if use_joypad:
		for d in _devices():
			if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP):
				return true
			var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
			if v.length() >= crouch_stick_min and v.y < 0.0 and rad_to_deg(absf(v.angle_to(Vector2.UP))) <= 60.0:
				return true
	return false


## True while the player asks to crouch.
func is_crouching() -> bool:
	if not enabled:
		return false
	if use_keyboard and Input.is_physical_key_pressed(crouch_key):
		return true
	if use_arrow_keys and Input.is_physical_key_pressed(KEY_DOWN):
		return true
	if use_joypad:
		for d in _devices():
			if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN):
				return true
	return _crouch_stick


func _stick_in_crouch_cone(slack_deg: float) -> bool:
	if not use_joypad:
		return false
	for d in _devices():
		var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if v.length() >= crouch_stick_min and v.y > 0.0 \
				and rad_to_deg(absf(v.angle_to(Vector2.DOWN))) <= crouch_cone_deg * 0.5 + slack_deg:
			return true
	return false


## True while the player asks to sprint (see sprint_toggle).
func is_sprinting() -> bool:
	if not enabled:
		return false
	return _sprint_on if sprint_toggle else _sprint_down()


func _sprint_down() -> bool:
	if use_keyboard and Input.is_physical_key_pressed(sprint_key):
		return true
	if use_joypad:
		for d in _devices():
			if Input.is_joy_button_pressed(d, sprint_button):
				return true
	return false


## True once for each jump press (kept for jump_buffer_time if not used).
func consume_jump() -> bool:
	if _jump_buffer > 0.0:
		_jump_buffer = 0.0
		return true
	return false


## True once for each kick press (kept for kick_buffer_time if not used).
func consume_kick() -> bool:
	if _kick_buffer > 0.0:
		_kick_buffer = 0.0
		return true
	return false


func _kick_down() -> bool:
	if use_keyboard and kick_mouse_button != MOUSE_BUTTON_NONE and Input.is_mouse_button_pressed(kick_mouse_button):
		return true
	if use_joypad:
		for d in _devices():
			if Input.is_joy_button_pressed(d, kick_button):
				return true
	return false


func _jump_down() -> bool:
	if use_keyboard and Input.is_physical_key_pressed(jump_key):
		return true
	if use_joypad:
		for d in _devices():
			if Input.is_joy_button_pressed(d, jump_button):
				return true
	return false


func get_axis() -> float:
	if not enabled:
		return 0.0
	var x := 0.0
	if use_keyboard:
		if Input.is_physical_key_pressed(KEY_A):
			x -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			x += 1.0
	if use_arrow_keys:
		if Input.is_physical_key_pressed(KEY_LEFT):
			x -= 1.0
		if Input.is_physical_key_pressed(KEY_RIGHT):
			x += 1.0
	if use_joypad:
		for d in _devices():
			var s := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
			if absf(s) > deadzone:
				x += signf(s) * inverse_lerp(deadzone, 1.0, absf(s))
			if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT):
				x -= 1.0
			if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT):
				x += 1.0
	return clampf(x, -1.0, 1.0)


func _devices() -> Array[int]:
	if joypad_device >= 0:
		return [joypad_device]
	return Input.get_connected_joypads()
