extends Node2D
## Hunt: shoot as many birds as you can before the time runs out.
## Hitting birds with consecutive arrows builds a combo multiplier.

@export var duration := 90.0
@export var max_combo := 5
## How far the archer may walk (global x).
@export var walk_min_x := 80.0
@export var walk_max_x := 900.0

var score := 0
var combo := 1
var time_left := 0.0
var running := false

@onready var archer: Archer = $Archer
@onready var spawner: BirdSpawner = $BirdSpawner
@onready var camera: ShakeCamera = $Camera
@onready var fx: Node2D = $FX
@onready var score_label: Label = %ScoreLabel
@onready var time_label: Label = %TimeLabel
@onready var combo_label: Label = %ComboLabel
@onready var hint_label: Label = %HintLabel
@onready var end_panel: Control = %EndPanel


func _ready() -> void:
	Arrow.world_wind = Vector2.ZERO
	time_left = duration
	end_panel.hide()
	spawner.bird_spawned.connect(_on_bird_spawned)
	archer.arrow_finished.connect(_on_arrow_finished)
	archer.fired.connect(func(_a: Arrow) -> void: _fade_hint())
	%AgainButton.pressed.connect(get_tree().reload_current_scene)
	%MenuButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))
	archer.ground = $Ground
	archer.set_move_range(walk_min_x, walk_max_x)
	archer.set_active(true)
	running = true
	_update_hud()


func _process(delta: float) -> void:
	if not running:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_end()
	_update_hud()


func _on_bird_spawned(bird: Bird) -> void:
	bird.shot_down.connect(_on_bird_shot)


func _on_bird_shot(bird: Bird, points: int, source: Node) -> void:
	if not running:
		return
	var gained := points * combo
	score += gained
	if source is Arrow:
		source.set_meta(&"scored", true)
	FloatingText.spawn(fx, bird.global_position + Vector2(0, -30), "+%d" % gained,
		Color(1, 0.85, 0.2) if combo > 1 else Color.WHITE, 44 + combo * 4)
	HitSpark.spawn(fx, bird.global_position, Color(0.95, 0.95, 0.95), 18)
	camera.shake(0.25)
	combo = mini(combo + 1, max_combo)
	_update_hud()


func _on_arrow_finished(arrow: Arrow) -> void:
	if not is_instance_valid(arrow):
		return
	if arrow.hit_target is Hurtbox and not arrow.has_meta(&"scored"):
		# Hit a bird that did not die (a goose): no combo change.
		HitSpark.spawn(fx, arrow.global_position, Color(0.9, 0.9, 0.9), 8)
		return
	if not arrow.has_meta(&"scored"):
		combo = 1
		_update_hud()


func _update_hud() -> void:
	score_label.text = "Score  %d" % score
	time_label.text = "%d" % ceili(time_left)
	combo_label.text = "x%d combo" % combo if combo > 1 else ""


func _fade_hint() -> void:
	if hint_label.modulate.a > 0.99:
		create_tween().tween_property(hint_label, "modulate:a", 0.0, 1.0)


func _end() -> void:
	running = false
	spawner.active = false
	archer.set_active(false)
	var best := Game.submit_hunt_score(score)
	%ResultLabel.text = "Score: %d\n%s" % [score, "New best!" if best else "Best: %d" % Game.hunt_best]
	end_panel.show()
	%AgainButton.grab_focus()
