extends DuelLevel
## Big Top: a circus tent. Each archer starts on a high platform (ladder up
## from the ring). A trapeze swings out from each platform: jump on, ride it,
## and leap off at the far end - maybe onto the other trapeze. Balloons hold
## sandbags over the platforms: pop one to drop it. A trampoline in the ring
## throws you up high (hold down to stand on it).


func build() -> void:
	d._indoors = true
	var dist := randf_range(1500.0, 1700.0)
	var x1 := 360.0
	var x2 := x1 + dist
	flat_floor(x1, x2, Color(0.72, 0.6, 0.42), Color(0.55, 0.45, 0.3))
	var tent := Interior.new()
	tent.name = "Tent"
	tent.look = Interior.Look.TENT
	tent.width = dist + 800.0
	tent.height = 1000.0
	tent.position = Vector2((x1 + x2) * 0.5, FLOOR_Y)
	add_back(tent)
	var plat_y := FLOOR_Y - 480.0
	for i in 2:
		var x := x1 if i == 0 else x2
		var inward := 1.0 if i == 0 else -1.0
		var tag := "L" if i == 0 else "R"
		deck("Platform" + tag, x - 110.0, x + 110.0, plat_y, PlatformDeck.Look.CIRCUS)
		ladder("Ladder" + tag, x - inward * 134.0, FLOOR_Y, 480.0)
		var swing := SwingPlatform.new()
		swing.name = "Trapeze" + tag
		swing.rope_length = 440.0
		swing.amplitude = 0.7
		swing.period = 3.4
		swing.phase = 0.0 if i == 0 else PI
		swing.bar_color = Color(0.85, 0.2, 0.2) if i == 0 else Color(0.2, 0.45, 0.85)
		swing.position = Vector2(x + inward * 360.0, plat_y - 440.0)
		add(swing)
		hanging_load("Sandbag" + tag, x + inward * 20.0, plat_y - 430.0, plat_y - 215.0, BrickPallet.Look.SANDBAG, Vector2(60, 70), CraneRope.Look.BALLOON)
		crate(Vector2(x + inward * 80.0, plat_y), 44.0)
		if i == 1:  # the left side has the seesaw there
			crate(Vector2(x + inward * 330.0, FLOOR_Y), 56.0, Crate.Style.BARREL)
		var cannon := CircusCannon.new()
		cannon.name = "Cannon" + tag
		cannon.facing = inward
		cannon.position = Vector2(x + inward * 190.0, FLOOR_Y)
		add(cannon)
		place(i, Vector2(x - inward * 30.0, plat_y), x1 - 330.0, x2 + 330.0)
	var tramp := Bouncer.new()
	tramp.name = "Trampoline"
	tramp.look = Bouncer.Look.TRAMPOLINE
	tramp.width = 200.0
	tramp.bounce = 1350.0
	tramp.position = Vector2((x1 + x2) * 0.5, FLOOR_Y - 70.0)
	add(tramp)
	var seesaw := Seesaw.new()
	seesaw.name = "Seesaw"
	seesaw.width = 220.0
	seesaw.position = Vector2((x1 + x2) * 0.5 - 380.0, FLOOR_Y)
	add(seesaw)
	d._frame_bottom = FLOOR_Y + 40.0
	d._frame_margin = 1000.0
