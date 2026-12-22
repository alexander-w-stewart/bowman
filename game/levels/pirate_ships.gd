extends DuelLevel
## Pirate Ships: two ships rocking on the sea, a rope ladder up to each
## crow's nest. Gunpowder kegs on deck blow up when shot, throwing boxes and
## archers about (and setting off other kegs). Knocked overboard? Splash: you
## lose some health and climb back aboard.

const SEA_Y := 1010.0
const DECK_Y := 900.0

var ships: Array[Ship] = []
var _home: Array[Vector2] = []  # start spot, in each ship's local space


func build() -> void:
	var dist := randf_range(1500.0, 1800.0)
	var c1 := 420.0
	var c2 := c1 + dist
	sky(Color(0.33, 0.58, 0.88), Color(0.86, 0.93, 0.97), Color(0.45, 0.62, 0.78), Color(0.3, 0.5, 0.68))
	flat_floor(c1, c2, Color(0.12, 0.3, 0.5), Color(0.1, 0.22, 0.36))
	d.ground.surface = PackedVector2Array([Vector2(c1 - 2500.0, SEA_Y + 300.0), Vector2(c2 + 2500.0, SEA_Y + 300.0)])
	for i in 2:
		var c := c1 if i == 0 else c2
		var f := 1 if i == 0 else -1
		var ship := Ship.new()
		ship.name = "Ship%d" % (i + 1)
		ship.facing = f
		ship.phase = i * 1.9
		ship.position = Vector2(c, DECK_Y)
		if i == 1:
			ship.hull_color = Color(0.3, 0.22, 0.2)
			ship.trim_color = Color(0.2, 0.4, 0.8)
			ship.sail_color = Color(0.2, 0.2, 0.22)
		add(ship)
		ships.append(ship)
		var mx := -f * ship.length * 0.12
		var nest := PlatformDeck.new()
		nest.look = PlatformDeck.Look.NEST
		nest.width = 120.0
		nest.position = Vector2(mx, -390.0)
		ship.add_child(nest)
		var lad := Ladder.new()
		lad.look = Ladder.Look.ROPE
		lad.height = 390.0
		lad.position = Vector2(mx - f * 80.0, 0.0)
		ship.add_child(lad)
		# Cargo: a barricade of barrels at the bow with a keg behind it, and
		# a keg by the mast. Boxes ride the deck.
		var bow := c + f * (ship.length * 0.5 - 50.0)
		crate(Vector2(bow, DECK_Y), Vector2(52, 64), Crate.Style.BARREL)
		crate(Vector2(bow - f * 56.0, DECK_Y), Vector2(52, 64), Crate.Style.BARREL)
		crate(Vector2(bow - f * 28.0, DECK_Y - 64.0), Vector2(52, 64), Crate.Style.BARREL)
		keg(Vector2(bow - f * 120.0, DECK_Y))
		keg(Vector2(c + mx + f * 40.0, DECK_Y))
		crate(Vector2(c - f * (ship.length * 0.5 - 50.0), DECK_Y), 56.0)
		var start := c + f * 10.0
		_home.append(Vector2(start - c, -2.0))
		place(i, Vector2(start, DECK_Y), c - ship.length * 0.5 + 30.0, c + ship.length * 0.5 - 30.0)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.z_index = 4
	sea.position = Vector2((c1 + c2) * 0.5, SEA_Y)
	d.add_child(sea)
	d._frame_bottom = SEA_Y + 60.0
	d._frame_margin = 1100.0


func process(_delta: float) -> void:
	for i in 2:
		var a: Archer = d.archers[i]
		if a.dead or a.global_position.y < SEA_Y + 30.0:
			continue
		# Overboard: splash, lose some health, climb back aboard.
		FloatingText.spawn(d.fx, Vector2(a.global_position.x, SEA_Y - 40.0), "SPLASH!", Color(0.7, 0.9, 1.0), 44)
		HitSpark.spawn(d.fx, Vector2(a.global_position.x, SEA_Y), Color(0.8, 0.92, 1.0), 20)
		a.health.damage(20.0, ships[i])
		if a.dead:
			continue
		a.global_position = ships[i].global_transform * _home[i] + Vector2(0, -60.0)
		a.knockback(Vector2(0, -300.0))
