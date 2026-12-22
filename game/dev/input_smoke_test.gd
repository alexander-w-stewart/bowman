extends Node
## Automated check of the human input path: loads Hunt, injects a mouse
## drag-and-release, and reports whether an arrow was fired and landed.
## Run:  engine/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://game/dev/input_smoke_test.tscn

var fired := 0
var finished := 0


func _ready() -> void:
	var hunt: Node = load("res://game/modes/hunt.tscn").instantiate()
	add_child(hunt)
	var archer: Archer = hunt.get_node("Archer")
	archer.fired.connect(func(a: Arrow) -> void:
		fired += 1
		print("fired: velocity ", a.velocity.round()))
	archer.arrow_finished.connect(func(a: Arrow) -> void:
		finished += 1
		print("landed at ", a.global_position.round(), " on ", a.hit_target))
	await get_tree().create_timer(0.5).timeout
	_mouse_button(Vector2(800, 500), true)
	for i in 10:
		await get_tree().process_frame
		_mouse_motion(Vector2(800, 500).lerp(Vector2(560, 640), (i + 1) / 10.0))
	await get_tree().process_frame
	_mouse_button(Vector2(560, 640), false)
	await get_tree().create_timer(6.0).timeout
	var ok := fired == 1 and finished == 1
	print("INPUT SMOKE TEST: ", "PASS" if ok else "FAIL (fired %d, finished %d)" % [fired, finished])
	get_tree().quit(0 if ok else 1)


func _mouse_button(pos: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)


func _mouse_motion(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)
