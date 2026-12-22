extends DuelLevel
## Treehouse Wars: each archer has a big tree with two treehouse floors joined
## by ladders, and a rope bridge out to a smaller tree. Bridge planks break
## with one arrow (drop whoever is on them!). Beehives hang from branches:
## shoot the rope and the hive drops and an angry swarm stings whoever is near.


func build() -> void:
	var dist := randf_range(1500.0, 1800.0)
	var t1 := 330.0
	var t2 := t1 + dist
	flat_floor(t1, t2, Color(0.33, 0.52, 0.25), Color(0.42, 0.32, 0.2))
	var low := FLOOR_Y - 250.0
	var high := FLOOR_Y - 500.0
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var t := t1 if i == 0 else t2
		var tag := "L" if i == 0 else "R"
		var inner := -s  # toward the middle
		var small_x := t + inner * 520.0
		for tree in [[t, Vector2(280, 900)], [small_x, Vector2(170, 640)]]:
			var sc := Scenery.new()
			sc.look = Scenery.Look.TREE
			sc.size = tree[1]
			sc.position = Vector2(tree[0], FLOOR_Y)
			add_back(sc)
		# Big tree: lower floor, top floor, ladders.
		var lo_out := t - inner * 160.0
		var lo_in := t + inner * 170.0
		deck("Low" + tag, lo_out, lo_in, low, PlatformDeck.Look.BRANCH)
		ladder("LadderLow" + tag, lo_out - inner * 24.0, FLOOR_Y, 250.0)
		var hi_in := t + inner * 120.0
		deck("High" + tag, t - inner * 150.0, hi_in, high, PlatformDeck.Look.BRANCH)
		ladder("LadderHigh" + tag, hi_in + inner * 24.0, low, 250.0)
		# Small tree's floor, and the rope bridge across.
		var sm_near := small_x - inner * 110.0
		deck("Small" + tag, sm_near, small_x + inner * 110.0, high, PlatformDeck.Look.BRANCH)
		_bridge(tag, hi_in + inner * 44.0, sm_near, high)
		# Cover.
		crate(Vector2(lo_in - inner * 30.0, low), 48.0)
		crate(Vector2(small_x + inner * 70.0, high), 56.0)
		crate(Vector2(t + inner * 300.0, FLOOR_Y), 64.0)
		# A beehive over the bridge and one over the ground in front.
		var mid := (hi_in + sm_near) * 0.5
		hanging_load("Hive%s1" % tag, mid, high - 330.0, high - 215.0, BrickPallet.Look.HIVE, Vector2(46, 58), CraneRope.Look.BRANCH)
		hanging_load("Hive%s2" % tag, t + inner * 300.0, high - 120.0, FLOOR_Y - 215.0, BrickPallet.Look.HIVE, Vector2(46, 58), CraneRope.Look.BRANCH)
		for spot in [Vector2(t + inner * 420.0, FLOOR_Y - 600.0), Vector2(t - inner * 60.0, FLOOR_Y - 640.0)]:
			var cones := PineCones.new()
			cones.position = spot
			add(cones)
		place(i, Vector2(t + inner * 40.0, low), t1 - 300.0, t2 + 300.0)
	for n in d.get_children():
		if n is BrickPallet and (n as BrickPallet).look == BrickPallet.Look.HIVE:
			(n as BrickPallet).min_crush = 10.0
			(n as BrickPallet).max_hurt = 15.0
	d._frame_bottom = FLOOR_Y + 40.0
	d._frame_margin = 1100.0


## A sagging bridge of planks between x a and b at height y: each plank
## breaks with one arrow.
func _bridge(tag: String, a: float, b: float, y: float) -> void:
	var w := 50.0
	var n := maxi(2, int(absf(b - a) / (w + 3.0)))
	var step := (b - a) / n
	for k in n:
		var t := (k + 0.5) / n
		var sag := sin(t * PI) * 22.0
		var p := crate(Vector2(a + step * (k + 0.5), y + sag + 14.0), Vector2(absf(step) - 3.0, 14.0), Crate.Style.PLANK, true, 1)
		p.name = "Plank%s%d" % [tag, k]
