extends Control
## Settings screen (from the main menu). Changes are saved straight away.
## Up/down picks an option; Enter / (A) or left/right changes it;
## Esc / (B) goes back.

const SPRINT_NAMES := ["Hold", "Toggle"]
const SPRINT_HELP := [
	"Sprint while Shift or the left-stick click is held down.",
	"Press Shift or click the left stick once to sprint; press again or stop to walk.",
]
const CROUCH_CONES := [45.0, 90.0, 135.0]
const CROUCH_NAMES := ["Narrow", "Normal", "Wide"]
const CROUCH_HELP := "Crouch by pushing the left stick down within %d° of straight down (S or down on the keyboard). Wider is easier to trigger, but walking diagonally may crouch by accident."

const FULLSCREEN_NAMES := ["Off", "On"]
const FULLSCREEN_HELP := [
	"Play in a window.",
	"Fill the whole screen.",
]

@onready var fullscreen_button: Button = %FullscreenButton
@onready var sprint_button: Button = %SprintButton
@onready var crouch_button: Button = %CrouchButton
@onready var help: Label = %Help


func _ready() -> void:
	fullscreen_button.pressed.connect(_change.bind(fullscreen_button, 1))
	sprint_button.pressed.connect(_change.bind(sprint_button, 1))
	crouch_button.pressed.connect(_change.bind(crouch_button, 1))
	for b: Button in [fullscreen_button, sprint_button, crouch_button, %BackButton]:
		b.focus_entered.connect(_refresh)
	%BackButton.pressed.connect(_back)
	fullscreen_button.grab_focus()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var vp := get_viewport()  # Grab it first: _back() leaves the scene tree.
	var focused := vp.gui_get_focus_owner()
	if event.is_action_pressed(&"ui_cancel"):
		_back()
	elif focused in [fullscreen_button, sprint_button, crouch_button] and event.is_action_pressed(&"ui_left"):
		_change(focused, -1)
	elif focused in [fullscreen_button, sprint_button, crouch_button] and event.is_action_pressed(&"ui_right"):
		_change(focused, 1)
	else:
		return
	vp.set_input_as_handled()


func _change(button: Button, step: int) -> void:
	if button == fullscreen_button:
		Game.settings.fullscreen = not Game.settings.fullscreen
	elif button == sprint_button:
		Game.settings.sprint_toggle = not Game.settings.sprint_toggle
	else:
		var i := wrapi(_cone_index() + step, 0, CROUCH_CONES.size())
		Game.settings.crouch_cone = CROUCH_CONES[i]
	Game.save_settings()
	Game.apply_settings()
	_refresh()


func _cone_index() -> int:
	var best := 0
	for i in CROUCH_CONES.size():
		if absf(CROUCH_CONES[i] - Game.settings.crouch_cone) < absf(CROUCH_CONES[best] - Game.settings.crouch_cone):
			best = i
	return best


func _refresh() -> void:
	var f := 1 if Game.settings.fullscreen else 0
	var s := 1 if Game.settings.sprint_toggle else 0
	var c := _cone_index()
	fullscreen_button.text = "Full screen:  < %s >" % FULLSCREEN_NAMES[f]
	sprint_button.text = "Sprint:  < %s >" % SPRINT_NAMES[s]
	crouch_button.text = "Crouch cone:  < %s  %d° >" % [CROUCH_NAMES[c], CROUCH_CONES[c]]
	if crouch_button.has_focus():
		help.text = CROUCH_HELP % int(CROUCH_CONES[c] / 2.0)
	elif fullscreen_button.has_focus():
		help.text = FULLSCREEN_HELP[f]
	elif sprint_button.has_focus():
		help.text = SPRINT_HELP[s]
	else:
		help.text = ""


func _back() -> void:
	Game.goto(Game.MAIN_MENU)
