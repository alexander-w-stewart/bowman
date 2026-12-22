extends Node2D
## Hunt: shoot as many birds as you can before the time runs out.
## Hitting birds with consecutive arrows builds a combo multiplier.
## One or two players (from the lobby, Game.hunt): with two, a wooden wall
## splits the field, each has their own half, score, combo and health, and the
## higher score wins - unless someone is shot down (by the other player or by
## their own arrow coming back down), which loses on the spot.

@export var duration := 90.0
@export var max_combo := 5
## How far a lone archer may walk (global x).
@export var walk_min_x := 80.0
@export var walk_max_x := 900.0
@export_group("Two players")
## The wall stands here; each player keeps split_gap/2 away from it.
@export var split_x := 960.0
@export var split_gap := 200.0
## Walk range of the whole field with two players.
@export var field_min_x := 80.0
@export var field_max_x := 1840.0
@export var wall_size := Vector2(48, 340)
## Seconds before your own arrow can hit you (so it can't on release).
@export var self_hit_delay := 0.25
## Chance that a bird flying right over an archer comes down to sit on their
## head (until they jump).
@export var perch_chance := 0.2

var time_left := 0.0
var running := false
## One entry per player: {archer, name, score, combo, score_label, combo_label}.
var players: Array[Dictionary] = []
var two_players := false

@onready var spawner: BirdSpawner = $BirdSpawner
@onready var camera: ShakeCamera = $Camera
@onready var fx: Node2D = $FX
@onready var time_label: Label = %TimeLabel
@onready var hint_label: Label = %HintLabel
@onready var end_panel: Control = %EndPanel


func _ready() -> void:
	Arrow.world_wind = Vector2.ZERO
	time_left = duration
	end_panel.hide()
	spawner.bird_spawned.connect(_on_bird_spawned)
	%AgainButton.pressed.connect(get_tree().reload_current_scene)
	%MenuButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))
	_setup_players()
	var extras := Extras.new()
	extras.name = "Extras"
	add_child(extras)
	var live: Array[Archer] = []
	for p in players:
		live.append(p.archer)
	extras.setup(self, live, fx, camera, $Backdrop, true)
	running = true
	_update_hud()


func _setup_players() -> void:
	var archers: Array[Archer] = [$Archer, $Archer2]
	var devices: Array[int] = [Game.hunt.p1_device, Game.hunt.p2_device]
	if devices[0] == -2 and devices[1] == -2:
		devices[0] = -1
	var two := devices[0] != -2 and devices[1] != -2
	two_players = two
	var labels := [[%ScoreLabel, %ComboLabel], [%P2ScoreLabel, %P2ComboLabel]]
	var bars: Array[ProgressBar] = [%P1Health, %P2Health]
	for i in 2:
		var a := archers[i]
		if devices[i] == -2:
			a.queue_free()
			continue
		var p := {"archer": a, "name": "Player %d" % (i + 1), "score": 0, "combo": 1,
			"score_label": labels[i][0], "combo_label": labels[i][1], "killed_by": null}
		players.append(p)
		a.ground = $Ground
		if two:
			a.set_input_devices(devices[i] == -1, devices[i] if devices[i] >= 0 else -2)
			if i == 0:
				a.set_move_range(field_min_x, split_x - split_gap * 0.5)
			else:
				a.set_move_range(split_x + split_gap * 0.5, field_max_x)
			(p.score_label as Label).add_theme_color_override(&"font_color", a.team_color.darkened(0.15))
			var bar := bars[i]
			bar.show()
			a.health.changed.connect(func(hp: float, mx: float) -> void: bar.value = hp / mx * 100.0)
			a.damaged.connect(_on_damaged.bind(p))
			a.died.connect(_on_died.bind(p))
			# Combo text goes under the health bar.
			(p.combo_label as Label).position.y = 132.0
		else:
			a.set_input_devices(true, -1)  # alone: any device
			a.facing = 1
			a.position.x = 260.0
			a.set_move_range(walk_min_x, walk_max_x)
		a.arrow_finished.connect(_on_arrow_finished.bind(p))
		a.fired.connect(_on_fired.bind(a))
		a.set_active(true)
	# A lone player uses the left labels, whoever they are.
	if not two:
		players[0].score_label = labels[0][0]
		players[0].combo_label = labels[0][1]
		players[0].name = ""
	(labels[1][0] as Label).visible = two
	(labels[1][1] as Label).visible = two
	if two:
		var wall := WoodenWall.new()
		wall.name = "Wall"
		wall.size = wall_size
		wall.position = Vector2(split_x, $Ground.height_at(split_x))
		add_child(wall)
		move_child(wall, $Ground.get_index())  # the ground hides its buried end


func _process(delta: float) -> void:
	if not running:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_end()
	_update_hud()
	_birds_on_heads()


## Easter egg: a bird passing right over an archer may land on their head. It
## stays there until they jump.
func _birds_on_heads() -> void:
	for p in players:
		var a: Archer = p.archer
		if a.figure.head_bird and (a.airborne or a.dead):
			a.figure.head_bird = false
			HitSpark.spawn(fx, a.head_point() + Vector2(0, -30), Color(0.2, 0.2, 0.22), 10)
			FloatingText.spawn(fx, a.head_point() + Vector2(0, -50), "flap flap", Color(1, 1, 1), 30)
	var birds: Node = spawner.container if spawner.container else self
	for n in birds.get_children():
		var bird := n as Bird
		if bird == null or bird.dead or bird.has_meta(&"looked"):
			continue
		for p in players:
			var a: Archer = p.archer
			if a.dead or a.figure.head_bird:
				continue
			var head := a.head_point()
			var dy := head.y - bird.global_position.y
			if absf(bird.global_position.x - head.x) < 40.0 and dy > 0.0 and dy < 500.0:
				bird.set_meta(&"looked", true)
				if randf() < perch_chance:
					_perch(bird, a)
				break


func _perch(bird: Bird, a: Archer) -> void:
	bird.set_process(false)
	bird.hurtbox.set_deferred("collision_layer", 0)
	var t := bird.create_tween()
	t.tween_property(bird, "global_position", a.head_point() + Vector2(0, -24), 0.6).set_trans(Tween.TRANS_SINE)
	await t.finished
	if not is_instance_valid(bird):
		return
	bird.queue_free()
	if is_instance_valid(a) and not a.dead and not a.airborne:
		a.figure.head_bird = true
		FloatingText.spawn(fx, a.head_point() + Vector2(0, -50), "tweet!", Color(1, 1, 1), 32)


func _on_bird_spawned(bird: Bird) -> void:
	bird.shot_down.connect(_on_bird_shot)


func _on_fired(arrow: Arrow, _shooter: Archer) -> void:
	_fade_hint()
	if two_players:
		# Your own arrow can come back down on you.
		arrow.exclude_until = self_hit_delay


func _on_damaged(amount: float, source: Node, p: Dictionary) -> void:
	var archer: Archer = p.archer
	var at := archer.aim_point()
	var head := false
	if source is Arrow:
		var arrow := source as Arrow
		at = arrow.global_position
		p.killed_by = arrow.shooter
		head = arrow.hit_target is Hurtbox and (arrow.hit_target as Hurtbox).part == &"head"
	FloatingText.spawn(fx, at + Vector2(0, -40), ("HEADSHOT  -%d" if head else "-%d") % roundi(amount), Color(1, 0.3, 0.25), 48 if head else 40)
	HitSpark.spawn(fx, at, Color(0.85, 0.1, 0.1), 16)
	camera.shake(0.45 if head else 0.3)


func _on_died(p: Dictionary) -> void:
	if running:
		_end(p)


func _player_for(source: Node) -> Dictionary:
	if source is Arrow:
		for p in players:
			if p.archer == (source as Arrow).shooter:
				return p
	return players[0]


func _on_bird_shot(bird: Bird, points: int, source: Node) -> void:
	if not running:
		return
	var p := _player_for(source)
	var gained: int = points * p.combo
	p.score += gained
	if source is Arrow:
		source.set_meta(&"scored", true)
	var archer: Archer = p.archer
	var color := Color(1, 0.85, 0.2) if p.combo > 1 else Color.WHITE
	if players.size() > 1:
		color = archer.team_color.lightened(0.35) if p.combo == 1 else archer.team_color.lightened(0.6)
	FloatingText.spawn(fx, bird.global_position + Vector2(0, -30), "+%d" % gained, color, 44 + p.combo * 4)
	HitSpark.spawn(fx, bird.global_position, Color(0.95, 0.95, 0.95), 18)
	camera.shake(0.25)
	p.combo = mini(p.combo + 1, max_combo)
	_update_hud()


func _on_arrow_finished(arrow: Arrow, p: Dictionary) -> void:
	if not is_instance_valid(arrow):
		return
	if arrow.hit_target is Hurtbox and not arrow.has_meta(&"scored"):
		# Hit a bird that did not die (a goose): no combo change.
		HitSpark.spawn(fx, arrow.global_position, Color(0.9, 0.9, 0.9), 8)
		return
	if not arrow.has_meta(&"scored"):
		p.combo = 1
		_update_hud()


func _update_hud() -> void:
	for p in players:
		var prefix: String = (p.name + "  ") if p.name != "" else "Score  "
		(p.score_label as Label).text = "%s%d" % [prefix, p.score]
		(p.combo_label as Label).text = "x%d combo" % p.combo if p.combo > 1 else ""
	time_label.text = "%d" % ceili(time_left)


func _fade_hint() -> void:
	if hint_label.modulate.a > 0.99:
		create_tween().tween_property(hint_label, "modulate:a", 0.0, 1.0)


## Ends the hunt. `shot_down`: the player who was killed (they lose).
func _end(shot_down: Dictionary = {}) -> void:
	running = false
	spawner.active = false
	var top := 0
	for p in players:
		if not (p.archer as Archer).dead:
			(p.archer as Archer).set_active(false)
		top = maxi(top, p.score)
	var best := Game.submit_hunt_score(top)
	var best_text := "New best!" if best else "Best: %d" % Game.hunt_best
	if players.size() == 1:
		%ResultLabel.text = "Score: %d\n%s" % [players[0].score, best_text]
	else:
		var a: Dictionary = players[0]
		var b: Dictionary = players[1]
		var verdict := "Draw!"
		var winner: Dictionary = {}
		if not shot_down.is_empty():
			winner = b if shot_down == a else a
			var own: bool = shot_down.killed_by == shot_down.archer
			verdict = "%s wins!  %s %s" % [winner.name, shot_down.name,
				"shot themselves" if own else "was shot down"]
			%TimeUpTitle.text = "Shot down!"
		elif a.score != b.score:
			winner = a if a.score > b.score else b
			verdict = "%s wins!" % winner.name
		%ResultLabel.text = "%s\n%s: %d    %s: %d\n%s" % [verdict, a.name, a.score, b.name, b.score, best_text]
		if not winner.is_empty():
			(winner.archer as Archer).play_celebrate()
	end_panel.show()
	%AgainButton.grab_focus()
