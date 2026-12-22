extends Control
## Settings screen (from the main menu). Changes are saved straight away.
## Enter / (A) or left/right changes the selected option; Esc / (B) goes back.

const SPRINT_NAMES := ["Hold", "Toggle"]
const SPRINT_HELP := [
	"Sprint while Shift or the left-stick click is held down.",
	"Press Shift or click the left stick once to sprint; press again or stop to walk.",
]

@onready var sprint_button: Button = %SprintButton
@onready var help: Label = %Help


func _ready() -> void:
	sprint_button.pressed.connect(_toggle_sprint)
	%BackButton.pressed.connect(_back)
	_refresh()
	sprint_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	var vp := get_viewport()  # Grab it first: _back() leaves the scene tree.
	if event.is_action_pressed(&"ui_cancel"):
		_back()
	elif sprint_button.has_focus() and (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right")):
		_toggle_sprint()
	else:
		return
	vp.set_input_as_handled()


func _toggle_sprint() -> void:
	Game.settings.sprint_toggle = not Game.settings.sprint_toggle
	Game.save_settings()
	Game.apply_settings()
	_refresh()


func _refresh() -> void:
	var i := 1 if Game.settings.sprint_toggle else 0
	sprint_button.text = "Sprint:  < %s >" % SPRINT_NAMES[i]
	help.text = SPRINT_HELP[i]


func _back() -> void:
	Game.goto(Game.MAIN_MENU)
