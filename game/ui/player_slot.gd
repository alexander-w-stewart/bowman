class_name PlayerSlot
extends PanelContainer
## One player card on the duel lobby: empty ("press to join") or claimed by
## a device (keyboard & mouse or a controller). Shows a stick figure in the
## player's team colour.

const EMPTY := -2
const KEYBOARD := -1

@export var player_name := "Player 1"
@export var team_color := Color(0.85, 0.2, 0.2)
@export_enum("Left:-1", "Right:1") var facing: int = 1
@export var joined_line_color := Color(0.08, 0.08, 0.1)
@export var empty_line_color := Color(0.72, 0.72, 0.75)
## Small text on an empty card.
@export var empty_hint := "Computer plays if nobody joins":
	set(v):
		empty_hint = v
		if is_node_ready() and is_empty():
			hint.text = v

## EMPTY, KEYBOARD (keyboard & mouse) or a joypad device id.
var device := EMPTY

@onready var title: Label = %Title
@onready var state: Label = %State
@onready var hint: Label = %Hint
@onready var figure: StickFigure = %Figure


func _ready() -> void:
	title.text = player_name
	title.add_theme_color_override("font_color", team_color)
	figure.accent_color = team_color
	figure.facing = facing
	clear()


func is_empty() -> bool:
	return device == EMPTY


func claim(dev: int, device_name: String) -> void:
	device = dev
	state.text = device_name
	hint.text = "Esc / (B) to leave"
	figure.line_color = joined_line_color
	figure.accent_color = team_color
	figure.play(&"celebrate", 0.05)
	await get_tree().create_timer(0.8).timeout
	if device != EMPTY:
		_rest()


func clear() -> void:
	device = EMPTY
	state.text = "Press Enter or (A) to join"
	hint.text = empty_hint
	figure.line_color = empty_line_color
	figure.accent_color = team_color.lerp(empty_line_color, 0.6)
	_rest()


## Back to the rest pose (idle does not key the arms), then idle.
func _rest() -> void:
	figure.play(&"RESET", 0.2)
	figure.anim.queue(&"idle")
