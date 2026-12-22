extends Node2D
## Duel: two archers take turns. Each turn may bring new wind. First to 0 HP loses.
## Either archer can be a human (hot-seat, same mouse/pad) or the computer.

@export var min_distance := 1300.0
@export var max_distance := 2000.0
## How far each archer may walk from their starting spot.
@export var walk_range := 220.0
@export var max_wind := 160.0
## Pause after an arrow lands before the next turn.
@export var turn_delay := 1.0

var current := 0
var game_over := false
var archers: Array[Archer] = []
var names := ["Player 1", "Player 2"]

@onready var ground: Ground = $Ground
@onready var camera: ShakeCamera = $Camera
@onready var fx: Node2D = $FX
@onready var turn_label: Label = %TurnLabel
@onready var wind_indicator: WindIndicator = %WindIndicator
@onready var hp_bars: Array[ProgressBar] = [%P1Health, %P2Health]
@onready var end_panel: Control = %EndPanel


func _ready() -> void:
	archers = [$Archer1, $Archer2]
	end_panel.hide()
	%AgainButton.pressed.connect(get_tree().reload_current_scene)
	%MenuButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))
	var ai_flags := [Game.duel.p1_ai, Game.duel.p2_ai]
	for i in 2:
		var a := archers[i]
		a.control = Archer.Controller.AI if ai_flags[i] else Archer.Controller.HUMAN
		a.ai.set_difficulty(Game.duel.ai_level)
		a.set_active(false)
		a.fired.connect(_on_fired)
		a.arrow_finished.connect(_on_arrow_finished)
		a.damaged.connect(_on_damaged.bind(i))
		a.died.connect(_on_died.bind(i))
		a.health.changed.connect(func(hp: float, mx: float) -> void: hp_bars[i].value = hp / mx * 100.0)
		names[i] = ("Computer %d" % (i + 1)) if ai_flags[i] else ("Player %d" % (i + 1))
	%P1Name.text = names[0]
	%P2Name.text = names[1]
	_build_terrain()
	current = randi() % 2
	_frame_both(true)
	await get_tree().create_timer(0.6, false).timeout
	_start_turn()


func _build_terrain() -> void:
	var dist := randf_range(min_distance, max_distance)
	var x1 := 300.0
	var x2 := x1 + dist
	var h1 := randf_range(820.0, 960.0)
	var h2 := randf_range(820.0, 960.0)
	var hill := randf_range(-60.0, 320.0)  # negative = valley
	var hill_w := randf_range(200.0, 420.0)
	var mid := (x1 + x2) * 0.5 + randf_range(-150.0, 150.0)
	var pts := PackedVector2Array()
	var x := x1 - 900.0
	while x <= x2 + 900.0:
		var t := smoothstep(x1 + 80.0, x2 - 80.0, x)
		var y := lerpf(h1, h2, t)
		y -= hill * exp(-pow((x - mid) / hill_w, 2.0))
		y += sin(x * 0.013) * 6.0 * t * (1.0 - t) * 4.0
		pts.append(Vector2(x, y))
		x += 30.0
	ground.surface = pts
	archers[0].position = Vector2(x1, ground.height_at(x1) + 2.0)
	archers[1].position = Vector2(x2, ground.height_at(x2) + 2.0)
	# Each archer may walk a little around their spot, never towards the middle
	# far enough to close the gap.
	archers[0].set_move_range(x1 - walk_range, x1 + walk_range)
	archers[1].set_move_range(x2 - walk_range, x2 + walk_range)
	for a in archers:
		a.ground = ground


func _frame_both(snap := false) -> void:
	var a := archers[0].global_position
	var b := archers[1].global_position
	var span := absf(b.x - a.x) + 700.0
	var z := clampf(1920.0 / span, 0.45, 1.0)
	camera.focus_on(Vector2((a.x + b.x) * 0.5, minf(a.y, b.y) - 1080.0 * 0.5 / z + 260.0 / z), Vector2(z, z))
	if snap:
		camera.snap()


func _start_turn() -> void:
	if game_over:
		return
	var wind := randf_range(-max_wind, max_wind) if Game.duel.wind else 0.0
	Arrow.world_wind = Vector2(wind, 0)
	wind_indicator.wind = wind
	wind_indicator.max_wind = max_wind
	var shooter := archers[current]
	turn_label.text = "%s's turn" % names[current]
	turn_label.add_theme_color_override("font_color", shooter.team_color)
	_frame_both()
	for i in 2:
		archers[i].set_active(i == current)
	if shooter.control == Archer.Controller.AI:
		shooter.ai_take_shot(archers[1 - current].aim_point())


func _on_fired(arrow: Arrow) -> void:
	archers[current].set_active(false)
	camera.follow = arrow


func _on_arrow_finished(arrow: Arrow) -> void:
	if is_instance_valid(arrow) and arrow.hit_target is StaticBody2D:
		HitSpark.spawn(fx, arrow.global_position, Color(0.45, 0.33, 0.2), 10)
	await get_tree().create_timer(turn_delay, false).timeout
	if game_over:
		return
	current = 1 - current
	_start_turn()


func _on_damaged(amount: float, source: Node, index: int) -> void:
	var at := archers[index].aim_point()
	if source is Arrow:
		at = (source as Arrow).global_position
	print("Duel: %s took %d damage (hp %d)" % [names[index], roundi(amount), roundi(archers[index].health.hp)])
	var head := source is Arrow and (source as Arrow).hit_target is Hurtbox and ((source as Arrow).hit_target as Hurtbox).part == &"head"
	FloatingText.spawn(fx, at + Vector2(0, -40), ("HEADSHOT  -%d" if head else "-%d") % roundi(amount), Color(1, 0.3, 0.25), 48 if head else 40)
	HitSpark.spawn(fx, at, Color(0.85, 0.1, 0.1), 16)
	camera.shake(0.45 if head else 0.3)


func _on_died(index: int) -> void:
	game_over = true
	var winner := 1 - index
	print("Duel over: %s wins" % names[1 - index])
	for a in archers:
		a.set_active(false)
	await get_tree().create_timer(1.3, false).timeout
	archers[winner].play_celebrate()
	camera.focus_on(archers[winner].global_position + Vector2(0, -200), Vector2(1, 1))
	%ResultLabel.text = "%s wins!" % names[winner]
	end_panel.show()
	%AgainButton.grab_focus()
