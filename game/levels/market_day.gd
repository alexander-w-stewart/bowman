extends DuelLevel
## Market Day: two shops on a market street, each with a balcony (ladder at
## the side) and a roof you can only reach by bouncing: land on a striped
## awning and it throws you high (hold down to stand on it). Fruit crates
## burst into rolling fruit that's slippery underfoot.


func build() -> void:
	var dist := randf_range(1500.0, 1800.0)
	var s1 := 340.0
	var s2 := s1 + dist
	sky(Color(0.36, 0.6, 0.9), Color(0.88, 0.93, 0.97), Color(0.66, 0.72, 0.78), Color(0.56, 0.66, 0.6))
	flat_floor(s1, s2, Color(0.62, 0.6, 0.56), Color(0.48, 0.46, 0.43))
	var shop_w := 440.0
	var shop_h := 440.0
	for i in 2:
		var s := s1 if i == 0 else s2
		var inward := 1.0 if i == 0 else -1.0
		var tag := "L" if i == 0 else "R"
		var shop := Scenery.new()
		shop.look = Scenery.Look.SHOP
		shop.size = Vector2(shop_w, shop_h)
		shop.color = Color(0.86, 0.72, 0.52) if i == 0 else Color(0.62, 0.76, 0.7)
		shop.sign_text = "FRUIT" if i == 0 else "BAKERY"
		shop.position = Vector2(s, FLOOR_Y)
		add_back(shop)
		var balcony_y := FLOOR_Y - 250.0
		deck("Balcony" + tag, s - inward * shop_w * 0.5, s + inward * shop_w * 0.5, balcony_y, PlatformDeck.Look.BALCONY)
		ladder("Ladder" + tag, s - inward * (shop_w * 0.5 + 24.0), FLOOR_Y, 250.0)
		deck("Roof" + tag, s - inward * shop_w * 0.5, s + inward * shop_w * 0.5, FLOOR_Y - shop_h, PlatformDeck.Look.STONE)
		# A market stall: its awning is a trampoline.
		var stall := Bouncer.new()
		stall.name = "Stall" + tag
		stall.width = 190.0
		stall.posts = 95.0
		stall.stripe_a = Color(0.85, 0.2, 0.2) if i == 0 else Color(0.2, 0.45, 0.85)
		stall.position = Vector2(s + inward * 420.0, FLOOR_Y - 95.0)
		add(stall)
		crate(Vector2(s + inward * 420.0 + inward * 130.0, FLOOR_Y), 56.0, Crate.Style.FRUIT)
		crate(Vector2(s + inward * 160.0, balcony_y), 50.0, Crate.Style.FRUIT)
		crate(Vector2(s + inward * 150.0, FLOOR_Y - shop_h), 50.0)
		for w in shop.window_rects():
			var pane := GlassPane.new()
			pane.size = w.size
			pane.position = w.get_center()
			add(pane)
		var lamp := Lantern.new()
		lamp.cord = 40.0
		lamp.position = Vector2(s + inward * 170.0, balcony_y + 16.0 + 40.0)
		add(lamp)
		place(i, Vector2(s + inward * 260.0, FLOOR_Y), s1 - 300.0, s2 + 300.0)
	# A shared stall in the middle of the street.
	var mid := Bouncer.new()
	mid.name = "StallMid"
	mid.width = 170.0
	mid.posts = 95.0
	mid.stripe_a = Color(0.25, 0.6, 0.3)
	mid.position = Vector2((s1 + s2) * 0.5, FLOOR_Y - 95.0)
	add(mid)
	crate(Vector2((s1 + s2) * 0.5 - 120.0, FLOOR_Y), 56.0, Crate.Style.FRUIT)
	crate(Vector2((s1 + s2) * 0.5 + 120.0, FLOOR_Y), 56.0, Crate.Style.FRUIT)
	Chicken.flock(d, 2, s1 + 300.0, s2 - 300.0, d.ground)
	d._frame_margin = 1100.0
