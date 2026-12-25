extends Node2D
## Duel: two archers fight in real time. Both walk, jump and shoot whenever
## their bow is loaded; the wind shifts every few seconds. First to 0 HP loses.
## Each archer is a human or the computer. With two humans, each uses their
## own device (keyboard & mouse, controller 1 or controller 2), chosen on the
## setup screen.

@export var min_distance := 1300.0
@export var max_distance := 2000.0
## Distance between the two cabins' middles on the Cabins level.
@export var cabin_min_distance := 1300.0
@export var cabin_max_distance := 1700.0
## Distance between the archers on the Warehouse level.
@export var warehouse_min_distance := 1100.0
@export var warehouse_max_distance := 1400.0
## Building site: distance between the towers, height between scaffold
## decks, and how high the brick pallets hang over the top decks.
@export var site_min_distance := 1700.0
@export var site_max_distance := 2000.0
@export var site_deck_gap := 240.0
@export var site_pallet_clearance := 230.0
## Warehouse walkways: deck height above the floor, how far past each
## archer's start they reach toward the middle, and the ladder's gap from the wall.
@export var platform_height := 280.0
@export var platform_reach := 230.0
@export var ladder_wall_gap := 16.0
## How far each archer may walk from their starting spot.
@export var walk_range := 300.0
@export var max_wind := 160.0
## Seconds between wind changes.
@export var wind_interval := 8.0
## Seconds after a shot before an archer can shoot again.
@export var duel_reload_time := 1.0
## Extra random pause (seconds) the computer waits between shots.
@export var ai_pause := Vector2(0.3, 1.2)

## Levels 4 and up: each a DuelLevel script that builds itself.
const LEVEL_SCRIPTS := [
	"res://game/levels/pirate_ships.gd",
	"res://game/levels/treehouse_wars.gd",
	"res://game/levels/gold_mine.gd",
	"res://game/levels/castle_siege.gd",
	"res://game/levels/haunted_library.gd",
	"res://game/levels/market_day.gd",
	"res://game/levels/frozen_fort.gd",
	"res://game/levels/big_top.gd",
	"res://game/levels/wild_west.gd",
	"res://game/levels/moon.gd",
]

var game_over := false
## The level's builder (levels 4+), or null.
var level: DuelLevel
var started := false
var archers: Array[Archer] = []
var names := ["Player 1", "Player 2"]
var _wind_left := 0.0
## Extra width the camera keeps around the two archers (more on levels with
## buildings, so both are in view).
var _frame_margin := 700.0
## If set, the camera always keeps this y (the floor) in view, zooming out
## when an archer is high up.
var _frame_bottom := NAN
## Indoors there is no wind.
var _indoors := false

@onready var ground: Ground = $Ground
@onready var camera: ShakeCamera = $Camera
@onready var fx: Node2D = $FX
@onready var banner: Label = %TurnLabel
@onready var wind_indicator: WindIndicator = %WindIndicator
@onready var hp_bars: Array[ProgressBar] = [%P1Health, %P2Health]
@onready var end_panel: Control = %EndPanel


func _ready() -> void:
	archers = [$Archer1, $Archer2]
	end_panel.hide()
	%AgainButton.pressed.connect(get_tree().reload_current_scene)
	%RandomButton.pressed.connect(Game.goto_random_duel)
	%MenuButton.pressed.connect(Game.goto.bind(Game.MAIN_MENU))
	var ai_flags := [Game.duel.p1_ai, Game.duel.p2_ai]
	for i in 2:
		var a := archers[i]
		a.control = Archer.Controller.AI if ai_flags[i] else Archer.Controller.HUMAN
		a.ai.set_difficulty(Game.duel.ai_level)
		a.reload_time = duel_reload_time
		a.set_active(false)
		a.arrow_finished.connect(_on_arrow_finished)
		a.damaged.connect(_on_damaged.bind(i))
		a.died.connect(_on_died.bind(i))
		a.health.changed.connect(func(hp: float, mx: float) -> void: hp_bars[i].value = hp / mx * 100.0)
		names[i] = ("Computer %d" % (i + 1)) if ai_flags[i] else ("Player %d" % (i + 1))
	_apply_inputs()
	Input.joy_connection_changed.connect(func(_d: int, _c: bool) -> void: _apply_inputs())
	_build_level()
	var extras := Extras.new()
	extras.name = "Extras"
	add_child(extras)
	extras.setup(self, archers, fx, camera, $Sky/Backdrop, not _indoors)
	_change_wind()
	_frame_both(true)
	banner.text = "Ready..."
	await get_tree().create_timer(1.0, false).timeout
	banner.text = "Fight!"
	started = true
	for i in 2:
		archers[i].set_active(true)
		if archers[i].control == Archer.Controller.AI:
			_ai_loop(i)
	await get_tree().create_timer(1.2, false).timeout
	if not game_over:
		banner.text = ""


## Gives each human archer their device. One human uses every device; two
## humans each use the device they joined the lobby with.
func _apply_inputs() -> void:
	var humans := archers.filter(func(a: Archer) -> bool: return a.control == Archer.Controller.HUMAN)
	for i in 2:
		var a := archers[i]
		var label: Label = %P1Name if i == 0 else %P2Name
		label.text = names[i]
		if a.control != Archer.Controller.HUMAN:
			continue
		var dev: int = Game.duel["p%d_device" % (i + 1)]
		if humans.size() == 1 or dev == -2:
			a.set_input_devices(true, -1)
			continue
		a.set_input_devices(dev == -1, dev if dev >= 0 else -2)
		label.text = "%s  ·  %s" % [names[i], preload("res://game/ui/duel_setup.gd").device_name(dev)]


func _process(delta: float) -> void:
	if not started or game_over:
		return
	if level:
		level.process(delta)
	_face_each_other()
	_frame_both()
	if Game.duel.wind and not _indoors:
		_wind_left -= delta
		if _wind_left <= 0.0:
			_change_wind()


## Nothing stops the archers walking past each other, so each turns to face
## the other once they have crossed (by a little, so they do not flicker).
func _face_each_other() -> void:
	for i in 2:
		var a := archers[i]
		var dx := archers[1 - i].global_position.x - a.global_position.x
		if absf(dx) > 30.0 and signf(dx) != float(a.facing) and not a.dead:
			a.facing = int(signf(dx))


func _change_wind() -> void:
	_wind_left = wind_interval
	var wind := randf_range(-max_wind, max_wind) if Game.duel.wind and not _indoors else 0.0
	wind_indicator.visible = not _indoors
	Arrow.world_wind = Vector2(wind, 0)
	wind_indicator.wind = wind
	wind_indicator.max_wind = max_wind


## The computer shoots at the other archer whenever its bow is loaded.
func _ai_loop(i: int) -> void:
	var a := archers[i]
	await get_tree().create_timer(randf_range(ai_pause.x, ai_pause.y), false).timeout
	while is_instance_valid(a) and not game_over and not a.dead:
		if a.can_shoot() and not a.ai.is_busy() and not archers[1 - i].get_meta(&"hidden", false):
			var foe := archers[1 - i]
			a.ai_take_shot(foe.aim_point(), [foe.head_point()])
			while is_inside_tree() and is_instance_valid(a) and a.ai.is_busy():
				await get_tree().process_frame
			if not is_inside_tree() or not is_instance_valid(a):
				return  # the duel was left (back to the menu)
			await get_tree().create_timer(randf_range(ai_pause.x, ai_pause.y), false).timeout
		else:
			await get_tree().create_timer(0.1, false).timeout


func _build_level() -> void:
	match Game.duel.get("level", 0):
		1:
			_build_cabins()
		2:
			_build_warehouse()
		3:
			_build_site()
		var n when n >= 4 and n - 4 < LEVEL_SCRIPTS.size():
			level = load(LEVEL_SCRIPTS[n - 4]).new()
			level.d = self
			_frame_bottom = DuelLevel.FLOOR_Y + 40.0
			level.build()
		_:
			_build_terrain()


## Cabins: two log cabins facing each other; each archer is in the upper room
## and shoots out of the window.
func _build_cabins() -> void:
	var dist := randf_range(cabin_min_distance, cabin_max_distance)
	var x1 := 300.0
	var x2 := x1 + dist
	var base := 980.0
	var dip := randf_range(20.0, 40.0)
	var pts := PackedVector2Array()
	var x := x1 - 1200.0
	while x <= x2 + 1200.0:
		# Flat under the cabins, a gentle dip between them.
		var t := smoothstep(x1 + 350.0, x2 - 350.0, x)
		var y := base + sin(t * PI) * dip + sin(x * 0.02) * 4.0 * sin(t * PI)
		pts.append(Vector2(x, y))
		x += 30.0
	ground.surface = pts
	for i in 2:
		var cx := x1 if i == 0 else x2
		var cabin := Cabin.new()
		cabin.name = "Cabin%d" % (i + 1)
		cabin.window_side = 1 if i == 0 else -1
		cabin.position = Vector2(cx, base)
		add_child(cabin)
		move_child(cabin, ground.get_index() + 1)
		var a := archers[i]
		var r := cabin.walk_range()
		# Start a little towards the window.
		var start := lerpf(r.x, r.y, 0.6 if i == 0 else 0.4)
		a.position = Vector2(start, cabin.height_at(start) + 2.0)
		a.set_move_range(r.x, r.y)
		a.ground = cabin
		# Glass in the window: the first arrow out shatters it.
		var pane := GlassPane.new()
		pane.name = "Window%d" % (i + 1)
		pane.dark_when_broken = false
		pane.size = Vector2(12, cabin.window_top - cabin.window_sill)
		pane.z_index = cabin.front_z_index + 1
		add_child(pane)
		pane.global_position = cabin.window_center()
	_frame_margin = 1350.0


## Warehouse: both archers on the floor of one hall, wooden boxes stacked
## between them. Arrows push boxes and break them after a few hits; boxes pile
## against the archers and can be climbed. No wind indoors.
func _build_warehouse() -> void:
	_indoors = true
	var dist := randf_range(warehouse_min_distance, warehouse_max_distance)
	var x1 := 300.0
	var x2 := x1 + dist
	var floor_y := 980.0
	ground.surface = PackedVector2Array([Vector2(x1 - 1500.0, floor_y), Vector2(x2 + 1500.0, floor_y)])
	ground.fill_color = Color(0.56, 0.56, 0.55)  # concrete floor
	ground.dirt_color = Color(0.4, 0.39, 0.38)
	var hall := Warehouse.new()
	hall.name = "Warehouse"
	hall.width = dist + 560.0
	hall.position = Vector2((x1 + x2) * 0.5, floor_y)
	add_child(hall)
	move_child(hall, ground.get_index())  # back wall behind the floor
	var sizes := [48.0, 64.0, 80.0]
	# Cover in front of each archer: two boxes, about crouching height.
	for sx in [x1 + randf_range(160.0, 210.0), x2 - randf_range(160.0, 210.0)]:
		_add_crate(Vector2(sx, floor_y), 64.0)
		_add_crate(Vector2(sx, floor_y - 64.0), 48.0)
	# Stacks in the middle, up to head height.
	var n := randi_range(3, 4)
	for i in n:
		var sx := lerpf(x1 + 380.0, x2 - 380.0, (i + 0.5) / n) + randf_range(-40.0, 40.0)
		var y := floor_y
		var width := 80.0
		for level in randi_range(2, 4):
			var choices := sizes.filter(func(s: float) -> bool: return s <= width)
			var size: float = choices.pick_random()
			_add_crate(Vector2(sx + randf_range(-6.0, 6.0), y), size)
			y -= size
			width = size
	for i in 2:
		_add_crate(Vector2(randf_range(x1 + 300.0, x2 - 300.0), floor_y), 48.0)
	# A raised walkway over each archer, reached by a ladder at the back wall,
	# with a few boxes on it.
	var inner := hall.inner_range(0.0)
	for side: float in [-1.0, 1.0]:
		var wall_x: float = inner.x if side < 0 else inner.y
		var ladder_x := wall_x - side * (ladder_wall_gap + 20.0)
		var near := ladder_x - side * 24.0
		var far := (x1 if side < 0 else x2) - side * platform_reach
		var deck := PlatformDeck.new()
		deck.name = "Platform%s" % ("L" if side < 0 else "R")
		deck.width = absf(far - near)
		deck.post_length = platform_height
		deck.position = Vector2((near + far) * 0.5, floor_y - platform_height)
		add_child(deck)
		move_child(deck, archers[0].get_index())
		var ladder := Ladder.new()
		ladder.name = "Ladder%s" % ("L" if side < 0 else "R")
		ladder.height = platform_height
		ladder.position = Vector2(ladder_x, floor_y)
		add_child(ladder)
		move_child(ladder, deck.get_index())
		var top := floor_y - platform_height
		# Front edge: a small box, with a second on top for cover.
		var edge := far + side * randf_range(30.0, 50.0)
		_add_crate(Vector2(edge, top), 48.0)
		_add_crate(Vector2(edge, top - 48.0), 48.0)
		# Two more along the walkway, clear of the ladder.
		var mid_size: float = [48.0, 64.0].pick_random()
		_add_crate(Vector2(lerpf(near, far, randf_range(0.45, 0.6)), top), mid_size)
		_add_crate(Vector2(lerpf(near, far, randf_range(0.3, 0.34)), top), 48.0)
	for w in hall.window_rects():
		_add_window(w)
	var r := hall.inner_range(40.0)
	for i in 2:
		var a := archers[i]
		var x := x1 if i == 0 else x2
		a.position = Vector2(x, floor_y + 2.0)
		a.ground = ground
		a.enable_world_collision(16)
		a.set_move_range(r.x, r.y)
	_frame_margin = 900.0


## Building site: a scaffold tower over each archer (two decks joined by
## ladders) and a tower crane between them, its jib holding a pallet of
## bricks over each tower's top deck. Shoot a rope and the pallet drops:
## it crushes whoever is under it and smashes the deck it lands on.
func _build_site() -> void:
	var dist := randf_range(site_min_distance, site_max_distance)
	var x1 := 300.0
	var x2 := x1 + dist
	var floor_y := 980.0
	ground.surface = PackedVector2Array([Vector2(x1 - 1500.0, floor_y), Vector2(x2 + 1500.0, floor_y)])
	ground.fill_color = Color(0.62, 0.52, 0.36)  # packed dirt
	ground.dirt_color = Color(0.48, 0.38, 0.26)
	var mid := (x1 + x2) * 0.5
	var crane := TowerCrane.new()
	crane.name = "Crane"
	crane.position = Vector2(mid, floor_y)
	crane.mast_height = site_deck_gap * 2.0 + 400.0
	add_child(crane)
	move_child(crane, ground.get_index())
	var d1 := floor_y - site_deck_gap
	var d2 := floor_y - site_deck_gap * 2.0
	for side: float in [-1.0, 1.0]:
		var x := x1 if side < 0 else x2
		var tag := "L" if side < 0 else "R"
		var outer := x + side * 200.0
		var inner := x - side * 220.0
		# Lower deck, ladder up from the ground at its outer end.
		_add_deck("Deck1" + tag, outer, inner, d1, site_deck_gap)
		_add_ladder("Ladder1" + tag, outer + side * 24.0, floor_y, site_deck_gap)
		# Top deck, shorter, ladder up from the lower deck at its inner end.
		var top_inner := inner + side * 90.0
		_add_deck("Deck2" + tag, outer, top_inner, d2, site_deck_gap)
		_add_ladder("Ladder2" + tag, top_inner - side * 24.0, d1, site_deck_gap)
		# Boxes: cover on the ground in front, on the lower deck's front and on top.
		_add_crate(Vector2(inner - side * 170.0, floor_y), 64.0)
		_add_crate(Vector2(inner - side * 170.0, floor_y - 64.0), 48.0)
		_add_crate(Vector2(inner + side * 30.0, d1), 48.0)
		_add_crate(Vector2(inner + side * 30.0, d1 - 48.0), 48.0)
		_add_crate(Vector2(outer - side * 30.0, d2), 48.0)
		# The pallet hanging over the top deck.
		var px := lerpf(outer, top_inner, 0.4)
		crane.jib_left = maxf(crane.jib_left, mid - px + 80.0)
		crane.jib_right = maxf(crane.jib_right, px - mid + 80.0)
		var pallet := BrickPallet.new()
		pallet.name = "Pallet" + tag
		pallet.position = Vector2(px, d2 - site_pallet_clearance - pallet.size.y * 0.5)
		add_child(pallet)
		move_child(pallet, archers[0].get_index())
		var rope := CraneRope.new()
		rope.name = "Rope" + tag
		rope.position = Vector2(px, crane.jib_bottom())
		rope.length = pallet.position.y - pallet.size.y * 0.5 - rope.position.y
		add_child(rope)
		move_child(rope, pallet.get_index())
		rope.load_path = rope.get_path_to(pallet)
		rope.cut.connect(func(_r: CraneRope) -> void: camera.shake(0.25))
	# A few loose boxes between the towers.
	for i in 3:
		if i == 1:
			continue
		_add_crate(Vector2(lerpf(x1 + 380.0, x2 - 380.0, (i + 0.5) / 3.0) + randf_range(-60.0, 60.0), floor_y), [48.0, 64.0, 80.0].pick_random())
	var seesaw := Seesaw.new()
	seesaw.name = "Seesaw"
	seesaw.position = Vector2(mid, floor_y)
	add_child(seesaw)
	move_child(seesaw, archers[0].get_index())
	_add_crate(Vector2(mid + 100.0, floor_y - seesaw.pivot_height - 12.0), 40.0)
	# Archers start just in front of their tower; step back under it for cover.
	for i in 2:
		var a := archers[i]
		a.position = Vector2(x1 + 290.0 if i == 0 else x2 - 290.0, floor_y + 2.0)
		a.ground = ground
		a.enable_world_collision(16)
	for a in archers:
		a.set_move_range(x1 - 300.0, x2 + 300.0)
	_frame_margin = 1500.0


## A pane of glass over a window (global rect), shattered by arrows.
func _add_window(r: Rect2) -> GlassPane:
	var pane := GlassPane.new()
	pane.size = r.size
	add_child(pane)
	move_child(pane, archers[0].get_index())
	pane.global_position = r.get_center()
	return pane


func _add_deck(deck_name: String, a: float, b: float, top: float, posts: float) -> PlatformDeck:
	var deck := PlatformDeck.new()
	deck.name = deck_name
	deck.width = absf(b - a)
	deck.post_length = posts
	deck.position = Vector2((a + b) * 0.5, top)
	add_child(deck)
	move_child(deck, archers[0].get_index())
	return deck


func _add_ladder(ladder_name: String, x: float, bottom: float, height: float) -> Ladder:
	var ladder := Ladder.new()
	ladder.name = ladder_name
	ladder.height = height
	ladder.position = Vector2(x, bottom)
	add_child(ladder)
	move_child(ladder, archers[0].get_index())
	return ladder


## Adds a box standing on `bottom` (its bottom middle).
func _add_crate(bottom: Vector2, size: float) -> Crate:
	var c := Crate.new()
	c.size = Vector2(size, size)
	c.position = bottom - Vector2(0, size * 0.5 + 0.5)
	c.sleeping = true
	add_child(c)
	move_child(c, archers[0].get_index())
	return c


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
	# Both may walk the whole valley, right up to each other.
	for a in archers:
		a.set_move_range(x1 - walk_range, x2 + walk_range)
	for a in archers:
		a.ground = ground
	Chicken.flock(self, 3, x1 + 250.0, x2 - 250.0, ground)
	for c in get_children():
		if c is Chicken:
			move_child(c, archers[0].get_index())


func _frame_both(snap := false) -> void:
	var a := archers[0].global_position
	var b := archers[1].global_position
	var span := absf(b.x - a.x) + _frame_margin
	var z := clampf(1920.0 / span, 0.45, 1.0)
	var top := minf(a.y, b.y)
	var fy := top - 1080.0 * 0.5 / z + 260.0 / z
	if not is_nan(_frame_bottom) and top + 260.0 / z < _frame_bottom:
		# Keep the floor in view too: fit from above the highest archer down to it.
		z = clampf(minf(z, 1080.0 / (_frame_bottom - top + 520.0)), 0.4, 1.0)
		fy = _frame_bottom - 540.0 / z
	camera.focus_on(Vector2((a.x + b.x) * 0.5, fy), Vector2(z, z))
	if snap:
		camera.snap()


func _on_arrow_finished(arrow: Arrow) -> void:
	if is_instance_valid(arrow) and arrow.hit_target is StaticBody2D:
		HitSpark.spawn(fx, arrow.global_position, Color(0.45, 0.33, 0.2), 10)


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
	if game_over:
		return  # An arrow already in the air killed the winner too: first death counts.
	game_over = true
	var winner := 1 - index
	print("Duel over: %s wins" % names[1 - index])
	for a in archers:
		a.set_active(false)
	banner.text = ""
	await get_tree().create_timer(1.3, false).timeout
	archers[winner].play_celebrate()
	camera.focus_on(archers[winner].global_position + Vector2(0, -200), Vector2(1, 1))
	%ResultLabel.text = "%s wins!" % names[winner]
	end_panel.show()
	%AgainButton.grab_focus()
