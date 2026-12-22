class_name AimController
extends Node
## Turns player input into aim signals, without needing any InputMap actions.
##
## Mouse / touch: press, drag back (like a slingshot) and release to shoot.
## Joypad: pull the right stick back to aim and draw; let it spring back to
## shoot (or press the right trigger). B / right-click cancels.
## Direction is the opposite of the drag; power (0..1) is the drag length.

signal aim_started
signal aim_changed(direction: Vector2, power: float)
signal aim_released(direction: Vector2, power: float)
signal aim_cancelled

enum Mode { NONE, MOUSE, STICK }

@export var enabled := true:
	set(v):
		if not v and _mode != Mode.NONE:
			_cancel()
		enabled = v
## Node used for the grab radius check (usually the archer).
@export var anchor: Node2D

@export_group("Mouse")
@export var use_mouse := true
## Press must start within this many screen pixels of the anchor (0 = anywhere).
@export var grab_radius := 0.0
## Drag distance in screen pixels that gives full power.
@export var max_drag_distance := 280.0
## Releases weaker than this cancel instead of shooting.
@export_range(0.0, 1.0) var min_release_power := 0.08

@export_group("Joypad")
@export var use_joypad := true
## -1 = any connected joypad.
@export var joypad_device := -1
@export_range(0.0, 0.9) var stick_deadzone := 0.25
## The shot uses the strongest pull within this window before the stick sprang back.
@export var stick_release_window := 0.12
@export_range(0.1, 1.0) var trigger_fire_threshold := 0.6

var direction := Vector2.RIGHT
var power := 0.0
var _mode := Mode.NONE
var _drag_start := Vector2.ZERO
var _history: Array = []  # [time, direction, power]
var _trigger_was_down := false


func is_aiming() -> bool:
	return _mode != Mode.NONE


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if use_mouse and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _mode == Mode.NONE and _in_grab_radius(mb.position):
				_mode = Mode.MOUSE
				_drag_start = mb.position
				power = 0.0
				aim_started.emit()
				get_viewport().set_input_as_handled()
			elif not mb.pressed and _mode == Mode.MOUSE:
				_release(direction, power)
				get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _mode != Mode.NONE:
			_cancel()
	elif use_mouse and event is InputEventMouseMotion and _mode == Mode.MOUSE:
		var drag: Vector2 = _drag_start - (event as InputEventMouseMotion).position
		if drag.length() > 4.0:
			direction = drag.normalized()
		power = clampf(drag.length() / max_drag_distance, 0.0, 1.0)
		aim_changed.emit(direction, power)
	elif use_joypad and event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed and jb.button_index == JOY_BUTTON_B and _mode == Mode.STICK and _device_ok(jb.device):
			_cancel()


func _process(_delta: float) -> void:
	if not enabled or not use_joypad or _mode == Mode.MOUSE:
		return
	var dev := _pick_device()
	if dev < 0:
		return
	var v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y))
	var trigger := Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT)
	var trigger_down := trigger > trigger_fire_threshold
	var now := Time.get_ticks_msec() / 1000.0
	if v.length() > stick_deadzone:
		if _mode == Mode.NONE:
			_mode = Mode.STICK
			_history.clear()
			aim_started.emit()
		direction = -v.normalized()
		power = clampf(inverse_lerp(stick_deadzone, 0.95, v.length()), 0.0, 1.0)
		_history.append([now, direction, power])
		while _history.size() > 0 and now - _history[0][0] > stick_release_window:
			_history.pop_front()
		aim_changed.emit(direction, power)
		if trigger_down and not _trigger_was_down:
			_release(direction, power)
	elif _mode == Mode.STICK:
		# The stick sprang back: shoot with the strongest recent pull.
		var best_dir := direction
		var best_pow := 0.0
		for h in _history:
			if h[2] > best_pow:
				best_pow = h[2]
				best_dir = h[1]
		_release(best_dir, best_pow)
	_trigger_was_down = trigger_down


func _pick_device() -> int:
	if joypad_device >= 0:
		return joypad_device
	var best := -1
	var best_len := 0.0
	for d in Input.get_connected_joypads():
		var l := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y)).length()
		if best < 0 or l > best_len:
			best = d
			best_len = l
	return best


func _device_ok(dev: int) -> bool:
	return joypad_device < 0 or joypad_device == dev


func _in_grab_radius(screen_pos: Vector2) -> bool:
	if grab_radius <= 0.0 or anchor == null:
		return true
	return anchor.get_global_transform_with_canvas().origin.distance_to(screen_pos) <= grab_radius


func _release(dir: Vector2, strength: float) -> void:
	_mode = Mode.NONE
	_history.clear()
	if strength < min_release_power:
		aim_cancelled.emit()
	else:
		aim_released.emit(dir, strength)
	power = 0.0


func _cancel() -> void:
	_mode = Mode.NONE
	_history.clear()
	power = 0.0
	aim_cancelled.emit()
