extends Control

@onready var archer: Archer = $World/Archer
@onready var hunt_button: Button = %HuntButton
@onready var best_label: Label = %BestLabel


func _ready() -> void:
	%HuntButton.pressed.connect(Game.open_lobby.bind(&"hunt"))
	%DuelButton.pressed.connect(Game.open_lobby.bind(&"duel"))
	%SettingsButton.pressed.connect(Game.goto.bind(Game.SETTINGS))
	%QuitButton.pressed.connect(get_tree().quit)
	best_label.text = "Best hunt: %d" % Game.hunt_best if Game.hunt_best > 0 else ""
	hunt_button.grab_focus()
	Arrow.world_wind = Vector2.ZERO
	archer.set_active(true)
	_shoot_loop()


func _shoot_loop() -> void:
	# The menu archer shoots at random spots in the sky now and then.
	while is_inside_tree():
		await get_tree().create_timer(randf_range(1.5, 3.0)).timeout
		if not is_inside_tree():
			return
		archer.ai_take_shot(Vector2(randf_range(900, 1800), randf_range(150, 500)))
