extends DuelLevel
## Wild West: a saloon and a bank on a dusty street, balconies up the
## ladders, barrels for cover, and a water tower in the middle. Shoot through
## one of its legs and the tank topples that way: a wave of water sweeps the
## street on that side, knocking over whoever is on the ground.


func build() -> void:
	var dist := randf_range(1600.0, 1900.0)
	var s1 := 340.0
	var s2 := s1 + dist
	sky(Color(0.45, 0.62, 0.85), Color(0.98, 0.9, 0.75), Color(0.86, 0.7, 0.5), Color(0.78, 0.6, 0.4))
	flat_floor(s1, s2, Color(0.86, 0.72, 0.5), Color(0.7, 0.55, 0.35))
	for i in 2:
		var s := s1 if i == 0 else s2
		var inward := 1.0 if i == 0 else -1.0
		var tag := "L" if i == 0 else "R"
		var house := Scenery.new()
		house.look = Scenery.Look.SALOON
		house.size = Vector2(440.0, 400.0)
		house.color = Color(0.72, 0.5, 0.32) if i == 0 else Color(0.6, 0.46, 0.36)
		house.sign_text = "SALOON" if i == 0 else "BANK"
		house.position = Vector2(s, FLOOR_Y)
		house.swing_doors = true
		add_back(house)
		var doors := SaloonDoors.new()
		doors.name = "Doors" + tag
		doors.position = Vector2(s, FLOOR_Y)
		add(doors)
		for w in house.window_rects():
			var pane := GlassPane.new()
			pane.size = w.size
			pane.position = w.get_center()
			add(pane)
		var cart := HayCart.new()
		cart.name = "HayCart" + tag
		cart.position = Vector2(s + inward * 480.0, FLOOR_Y - cart.size.y * 0.5 - 0.5)
		cart.sleeping = true
		add(cart)
		var balcony := FLOOR_Y - 240.0
		deck("Balcony" + tag, s - inward * 220.0, s + inward * 220.0, balcony, PlatformDeck.Look.BALCONY)
		ladder("Ladder" + tag, s - inward * 244.0, FLOOR_Y, 240.0)
		crate(Vector2(s + inward * 180.0, balcony), Vector2(48, 60), Crate.Style.BARREL)
		crate(Vector2(s + inward * 340.0, FLOOR_Y), Vector2(52, 64), Crate.Style.BARREL)
		crate(Vector2(s + inward * 340.0, FLOOR_Y - 64.0), 44.0)
		place(i, Vector2(s + inward * 250.0, FLOOR_Y), s1 - 300.0, s2 + 300.0)
	var tower := WaterTower.new()
	tower.name = "WaterTower"
	tower.position = Vector2((s1 + s2) * 0.5, FLOOR_Y)
	add_back(tower)
	tower.build(d, d.archers[0])
	tower.toppled.connect(func(_dir: int) -> void: d.camera.shake(0.6))
	Chicken.flock(d, 3, s1 + 300.0, s2 - 300.0, d.ground)
	d._frame_margin = 1150.0
