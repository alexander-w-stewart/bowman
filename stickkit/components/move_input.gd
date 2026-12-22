class_name MoveInput
extends Node
## Movement input with no InputMap needed: A/D (and the arrow keys) or the
## left stick / d-pad to walk, Space or the A button to jump.
## Read get_axis() each frame: -1 = left, 1 = right, 0 = no input.
## consume_jump() returns true once per jump press.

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

var _jump_was_down := false
var _jump_buffer := 0.0


func _ready() -> void:
	# Keep watching the button while paused, so the press that closes a menu
	# does not count as a jump afterwards.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_jump_was_down = _jump_down()


func _process(delta: float) -> void:
	var down := _jump_down()
	if down and not _jump_was_down and enabled and not get_tree().paused:
		_jump_buffer = jump_buffer_time
	elif _jump_buffer > 0.0 and not get_tree().paused:
		_jump_buffer -= delta
	_jump_was_down = down


## True once for each jump press (kept for jump_buffer_time if not used).
func consume_jump() -> bool:
	if _jump_buffer > 0.0:
		_jump_buffer = 0.0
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
