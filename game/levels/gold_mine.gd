extends DuelLevel
## Gold Mine: a mine cut away from the side. A rock ledge over each archer,
## reached by a ladder. Mine carts on the rails roll when shot and run over
## whoever is in the way; TNT crates explode; and a boulder wedged in the
## roof over each side falls when you shoot out the beam holding it.


func build() -> void:
	d._indoors = true
	var dist := randf_range(1200.0, 1500.0)
	var x1 := 320.0
	var x2 := x1 + dist
	flat_floor(x1, x2, Color(0.4, 0.33, 0.27), Color(0.3, 0.25, 0.2))
	var mine := Interior.new()
	mine.name = "Mine"
	mine.look = Interior.Look.MINE
	mine.width = dist + 640.0
	mine.height = 760.0
	mine.position = Vector2((x1 + x2) * 0.5, FLOOR_Y)
	add_back(mine)
	var inner := mine.inner_range(0.0)
	var ledge_y := FLOOR_Y - 320.0
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var inward := -s
		var wall := inner.x if i == 0 else inner.y
		var x := x1 if i == 0 else x2
		var tag := "L" if i == 0 else "R"
		var lad_x := wall + inward * 36.0
		var ledge_far := x + inward * 200.0
		deck("Ledge" + tag, lad_x + inward * 24.0, ledge_far, ledge_y, PlatformDeck.Look.ROCK)
		ladder("Ladder" + tag, lad_x, FLOOR_Y, 320.0)
		keg(Vector2(lad_x + inward * 110.0, ledge_y), true)
		crate(Vector2(ledge_far - inward * 30.0, ledge_y), 48.0)
		# A boulder in the roof over the archer's spot, on a beam.
		var start := ledge_far + inward * 90.0
		var rock := BrickPallet.new()
		rock.name = "Boulder" + tag
		rock.look = BrickPallet.Look.ROCK
		rock.size = Vector2(110, 90)
		rock.smash_speed = 99999.0
		rock.position = Vector2(start, FLOOR_Y - 760.0 + 60.0)
		add(rock)
		var beam := crate(Vector2(start, rock.position.y + 45.0 + 18.0), Vector2(150, 18), Crate.Style.PLANK, true, 2)
		beam.name = "Beam" + tag
		beam.broken.connect(func(_c: Crate) -> void: rock.drop())
		# TNT on the floor and a cart between the archers.
		keg(Vector2(x + inward * 520.0, FLOOR_Y), true)
		place(i, Vector2(start, FLOOR_Y), inner.x + 20.0, inner.y - 20.0)
	for k in 2:
		var cart := crate(Vector2(lerpf(x1, x2, 0.38 + k * 0.24), FLOOR_Y), Vector2(96, 64), Crate.Style.CART, false, 8)
		cart.name = "Cart%d" % k
		cart.friction = 0.02
		cart.arrow_mass = 0.9
		cart.density = 1.4
		cart.hurt_speed = 220.0
		cart.max_hurt = 30.0
	crate(Vector2((x1 + x2) * 0.5, FLOOR_Y), 64.0)
	for lx in [x1 + 520.0, (x1 + x2) * 0.5 + 140.0, x2 - 520.0]:
		var lamp := Lantern.new()
		lamp.cord = 170.0
		lamp.position = Vector2(lx, FLOOR_Y - 760.0 + 40.0 + 170.0)
		add(lamp)
	light_hud()
	d._frame_margin = 1350.0
