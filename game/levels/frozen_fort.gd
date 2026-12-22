extends DuelLevel
## Frozen Fort: two ice forts on a frozen field. The ground is slippery: you
## speed up and slow down slowly. Each archer starts under their fort's ice
## shelf, with icicles hanging over their head - shoot the other side's
## icicles to drop them. Ice blocks crack, then shatter. Snowmen make cover.


func build() -> void:
	var dist := randf_range(1500.0, 1800.0)
	var f1 := 340.0
	var f2 := f1 + dist
	sky(Color(0.55, 0.7, 0.88), Color(0.93, 0.96, 0.99), Color(0.82, 0.88, 0.94), Color(0.92, 0.95, 0.98))
	flat_floor(f1, f2, Color(0.95, 0.97, 1.0), Color(0.72, 0.82, 0.92))
	d.ground.set_meta(&"slippery", true)
	for i in 2:
		var f := f1 if i == 0 else f2
		var inward := 1.0 if i == 0 else -1.0
		var tag := "L" if i == 0 else "R"
		var fort := Scenery.new()
		fort.look = Scenery.Look.FORT
		fort.size = Vector2(420.0, 560.0)
		fort.color = Color(0.78, 0.88, 0.96)
		fort.position = Vector2(f, FLOOR_Y)
		add_back(fort)
		var shelf := FLOOR_Y - 300.0
		var top := FLOOR_Y - 560.0
		deck("Shelf" + tag, f - inward * 210.0, f + inward * 280.0, shelf, PlatformDeck.Look.ICE)
		ladder("LadderShelf" + tag, f - inward * 234.0, FLOOR_Y, 300.0, Ladder.Look.ICE)
		deck("Top" + tag, f - inward * 150.0, f + inward * 210.0, top, PlatformDeck.Look.ICE)
		ladder("LadderTop" + tag, f - inward * 174.0, shelf, 260.0, Ladder.Look.ICE)
		# Icicles under the shelf, over the archer's spot.
		for k in 4:
			var ice := BrickPallet.new()
			ice.name = "Icicle%s%d" % [tag, k]
			ice.look = BrickPallet.Look.ICICLE
			ice.size = Vector2(24, 66)
			ice.drop_when_shot = true
			ice.shatter_on_land = true
			ice.min_crush = 20.0
			ice.max_hurt = 30.0
			ice.smash_speed = 99999.0
			ice.position = Vector2(f + inward * (120.0 + k * 50.0), shelf + 30.0 + 33.0)
			add(ice)
		# Ice block walls and a snowman.
		for k in 2:
			crate(Vector2(f + inward * 340.0, FLOOR_Y - k * 52.0), 52.0, Crate.Style.ICE, false, 2)
			crate(Vector2(f + inward * 392.0, FLOOR_Y), 52.0, Crate.Style.ICE, false, 2)
		crate(Vector2(f + inward * 250.0, shelf), 46.0, Crate.Style.ICE, false, 2)
		crate(Vector2(f + inward * 180.0, top), 46.0, Crate.Style.ICE, false, 2)
		crate(Vector2(f + inward * 520.0, FLOOR_Y), Vector2(64, 110), Crate.Style.SNOWMAN, false, 2)
		place(i, Vector2(f + inward * 190.0, FLOOR_Y), f - inward * 300.0, (f1 + f2) * 0.5 - inward * 80.0)
	d._frame_margin = 1100.0
