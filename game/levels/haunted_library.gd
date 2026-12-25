extends DuelLevel
## Haunted Library: tall bookcases to stand on, with rolling library ladders
## - while on one, left/right rolls it along its rail. Chandeliers hang from
## chains: shoot a chain and the chandelier crashes down in a shower of glass.


func build() -> void:
	d._indoors = true
	var dist := randf_range(1300.0, 1600.0)
	var x1 := 330.0
	var x2 := x1 + dist
	flat_floor(x1, x2, Color(0.42, 0.26, 0.16), Color(0.3, 0.18, 0.1))
	var room := Interior.new()
	room.name = "Library"
	room.look = Interior.Look.LIBRARY
	room.width = dist + 700.0
	room.height = 860.0
	room.position = Vector2((x1 + x2) * 0.5, FLOOR_Y)
	add_back(room)
	var inner := room.inner_range(0.0)
	var ceiling := FLOOR_Y - 860.0
	for i in 2:
		var inward := 1.0 if i == 0 else -1.0
		var wall := inner.x if i == 0 else inner.y
		var x := x1 if i == 0 else x2
		var tag := "L" if i == 0 else "R"
		# Tall bookcase against the wall, a lower one nearer the middle.
		var tall_a := wall + inward * 40.0
		var tall_b := x + inward * 40.0
		var tall_top := FLOOR_Y - 430.0
		deck("Tall" + tag, tall_a, tall_b, tall_top, PlatformDeck.Look.SHELF)
		var lad := ladder("Rolling" + tag, tall_a + inward * 40.0, FLOOR_Y, 430.0, Ladder.Look.LIBRARY)
		lad.rail_min_x = minf(tall_a, tall_b) + 30.0
		lad.rail_max_x = maxf(tall_a, tall_b) - 30.0
		var low_a := x + inward * 220.0
		var low_b := x + inward * 400.0
		var low_top := FLOOR_Y - 250.0
		deck("Low" + tag, low_a, low_b, low_top, PlatformDeck.Look.SHELF)
		var lad2 := ladder("Rolling2" + tag, low_b - inward * 30.0, FLOOR_Y, 250.0, Ladder.Look.LIBRARY)
		lad2.rail_min_x = minf(low_a, low_b) + 30.0
		lad2.rail_max_x = maxf(low_a, low_b) - 30.0
		# Books to hide behind.
		crate(Vector2(tall_b - inward * 30.0, tall_top), 50.0, Crate.Style.BOOKS)
		crate(Vector2(low_b - inward * 80.0, low_top), 50.0, Crate.Style.BOOKS)
		crate(Vector2(x + inward * 520.0, FLOOR_Y), 56.0, Crate.Style.BOOKS)
		# Chandeliers: over the tall bookcase and over the archer's spot.
		var start := x + inward * 120.0
		_chandelier("Top" + tag, (tall_a + tall_b) * 0.5 + inward * 30.0, ceiling, tall_top - 215.0)
		_chandelier("Floor" + tag, start, ceiling, FLOOR_Y - 215.0)
		place(i, Vector2(start, FLOOR_Y), inner.x + 20.0, inner.y - 20.0)
	var ghost := LibraryGhost.new()
	ghost.name = "Ghost"
	for n in d.get_children():
		if n is PlatformDeck:
			var deck := n as PlatformDeck
			ghost.spots.append(deck.global_position + Vector2(randf_range(-0.3, 0.3) * deck.width, -10.0))
	add(ghost, false)
	light_hud()
	d._frame_margin = 1000.0


func _chandelier(tag: String, x: float, ceiling: float, bottom: float) -> void:
	var c := hanging_load(tag, x, ceiling, bottom, BrickPallet.Look.CHANDELIER, Vector2(150, 90), CraneRope.Look.CHAIN)
	c.shatter_on_land = true
	c.min_crush = 35.0
	c.max_hurt = 50.0
	c.smash_speed = 99999.0
