extends DuelLevel
## Castle Siege: two stone castles. Each archer starts on the battlements
## behind stone merlons that crumble a block at a time. The gate is shut by a
## drawbridge held up by a chain: shoot the chain and the bridge slams down
## over the moat - and the way into that castle is open.


func build() -> void:
	var dist := randf_range(1500.0, 1800.0)
	var c1 := 360.0
	var c2 := c1 + dist
	var half := 180.0
	var bridge := 240.0
	var g1 := c1 + half
	var g2 := c2 - half
	d.ground.surface = PackedVector2Array([
		Vector2(c1 - 1600.0, FLOOR_Y), Vector2(g1, FLOOR_Y), Vector2(g1 + 12.0, FLOOR_Y + 70.0),
		Vector2(g1 + bridge - 12.0, FLOOR_Y + 70.0), Vector2(g1 + bridge, FLOOR_Y),
		Vector2(g2 - bridge, FLOOR_Y), Vector2(g2 - bridge + 12.0, FLOOR_Y + 70.0),
		Vector2(g2 - 12.0, FLOOR_Y + 70.0), Vector2(g2, FLOOR_Y), Vector2(c2 + 1600.0, FLOOR_Y)])
	d.ground.fill_color = Color(0.36, 0.52, 0.26)
	d.ground.dirt_color = Color(0.4, 0.31, 0.22)
	var first := FLOOR_Y - 270.0
	var top := FLOOR_Y - 540.0
	for i in 2:
		var c := c1 if i == 0 else c2
		var inward := 1.0 if i == 0 else -1.0
		var tag := "L" if i == 0 else "R"
		var keep := Scenery.new()
		keep.look = Scenery.Look.CASTLE
		keep.size = Vector2(half * 2.0, 560.0)
		keep.color = Color(0.64, 0.62, 0.58) if i == 0 else Color(0.5, 0.5, 0.53)
		keep.flag_side = 1 if i == 0 else -1
		keep.position = Vector2(c, FLOOR_Y)
		add_back(keep)
		deck("First" + tag, c - inward * half, c + inward * 120.0, first, PlatformDeck.Look.STONE)
		ladder("LadderFirst" + tag, c + inward * 144.0, FLOOR_Y, 270.0)
		deck("Top" + tag, c - inward * 120.0, c + inward * half, top, PlatformDeck.Look.STONE)
		ladder("LadderTop" + tag, c - inward * 144.0, first, 270.0)
		# Merlons along the front of the battlements: stone blocks that crack
		# and break (two hits each).
		for k in 3:
			var m := crate(Vector2(c + inward * (162.0 - k * 46.0), top), Vector2(40, 58), Crate.Style.STONE, true, 2)
			m.name = "Merlon%s%d" % [tag, k]
			if k == 1:
				m.size = Vector2(40, 30)  # a gap to shoot through
				m.position.y = top - 15.5
		# The drawbridge, raised, held by a chain.
		var gate := c + inward * half
		var db := Drawbridge.new()
		db.name = "Drawbridge" + tag
		db.length = bridge
		db.opens_to = int(inward)
		db.position = Vector2(gate + inward * 13.0, FLOOR_Y)
		add(db)
		var chain := CraneRope.new()
		chain.name = "Chain" + tag
		chain.look = CraneRope.Look.CHAIN
		chain.hit_width = 20.0
		chain.position = Vector2(gate + inward * 13.0, FLOOR_Y - 330.0)
		chain.length = 90.0
		add(chain)
		chain.load_path = chain.get_path_to(db)
		chain.cut.connect(func(_r: CraneRope) -> void: d.camera.shake(0.3))
		var pc := Portcullis.new()
		pc.name = "Portcullis" + tag
		pc.position = Vector2(gate - inward * 16.0, FLOOR_Y)
		add(pc)
		var pchain := CraneRope.new()
		pchain.name = "PortChain" + tag
		pchain.look = CraneRope.Look.CHAIN
		pchain.position = Vector2(gate - inward * 16.0, top + 20.0)
		pchain.length = (FLOOR_Y - pc.raised - pc.height) - (top + 20.0)
		add(pchain)
		pchain.load_path = pchain.get_path_to(pc)
		pchain.cut.connect(func(_r: CraneRope) -> void: d.camera.shake(0.3))
		crate(Vector2(c - inward * 60.0, FLOOR_Y), 56.0)
		place(i, Vector2(c + inward * 20.0, top), c1 - 300.0, c2 + 300.0)
	for k in 3:
		crate(Vector2(lerpf(g1 + bridge + 120.0, g2 - bridge - 120.0, (k + 0.5) / 3.0), FLOOR_Y), [56.0, 64.0, 48.0][k], Crate.Style.BARREL if k == 1 else Crate.Style.WOOD)
	for a in d.archers:
		a.world_mask |= 64  # bump into a lowered portcullis (arrows fly between the bars)
	d._frame_bottom = FLOOR_Y + 40.0
	d._frame_margin = 1100.0
