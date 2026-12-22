extends Control

@onready var p1: OptionButton = %P1Option
@onready var p2: OptionButton = %P2Option
@onready var level: OptionButton = %LevelOption
@onready var wind: CheckButton = %WindCheck


func _ready() -> void:
	p1.selected = 1 if Game.duel.p1_ai else 0
	p2.selected = 1 if Game.duel.p2_ai else 0
	level.selected = Game.duel.ai_level
	wind.button_pressed = Game.duel.wind
	%StartButton.pressed.connect(_start)
	%BackButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))
	%StartButton.grab_focus()


func _start() -> void:
	Game.duel.p1_ai = p1.selected == 1
	Game.duel.p2_ai = p2.selected == 1
	Game.duel.ai_level = level.selected
	Game.duel.wind = wind.button_pressed
	Game.save_settings()
	Game.goto(Game.DUEL)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		Game.goto(Game.MAIN_MENU)
