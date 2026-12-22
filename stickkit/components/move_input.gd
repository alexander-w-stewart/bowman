class_name MoveInput
extends Node
## Horizontal movement input with no InputMap needed: A/D (and the arrow keys)
## on the keyboard, the left stick or d-pad on a controller.
## Read get_axis() each frame: -1 = left, 1 = right, 0 = no input.

@export var enabled := true
@export var use_keyboard := true
@export var use_arrow_keys := true
@export var use_joypad := true
## Which controller to read (-1 = any connected one).
@export var joypad_device := -1
## Stick values below this count as zero.
@export_range(0.0, 0.9) var deadzone := 0.25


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
