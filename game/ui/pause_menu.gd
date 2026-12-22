extends CanvasLayer
## Drop into any game scene: Esc / P / Start toggles pause.

@onready var panel: Control = $Center


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.hide()
	%ResumeButton.pressed.connect(toggle)
	%RestartButton.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
	%MenuButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	get_tree().paused = not get_tree().paused
	panel.visible = get_tree().paused
	if panel.visible:
		%ResumeButton.grab_focus()
