extends DuelLevel
## Moon (secret: wiggle the level picker back and forth across Hills ten
## times). Low gravity for jumps, boxes and arrows, no wind, craters, the
## Earth in a starry sky, and a lander and a flag to hide behind.


func build() -> void:
	d._indoors = true  # no wind on the Moon (the sky still shows)
	var b := d.get_node_or_null("Sky/Backdrop") as Backdrop
	if b:
		b.night = true
	sky(Color(0.02, 0.02, 0.06), Color(0.07, 0.07, 0.14), Color(0.28, 0.28, 0.32), Color(0.4, 0.4, 0.43))
	var dist := randf_range(1500.0, 1900.0)
	var x1 := 320.0
	var x2 := x1 + dist
	var craters: Array[Vector3] = []  # x, radius, depth
	for i in 4:
		craters.append(Vector3(lerpf(x1 + 250.0, x2 - 250.0, (i + 0.5) / 4.0) + randf_range(-80, 80), randf_range(90, 160), randf_range(25, 45)))
	var pts := PackedVector2Array()
	var x := x1 - 1500.0
	while x <= x2 + 1500.0:
		var y := FLOOR_Y
		for c in craters:
			var u := (x - c.x) / c.y
			if absf(u) < 1.0:
				y += c.z * (1.0 - u * u) - 0.0
			elif absf(u) < 1.35:
				y -= c.z * 0.35 * sin((absf(u) - 1.0) / 0.35 * PI)  # the rim
		pts.append(Vector2(x, y))
		x += 20.0
	d.ground.surface = pts
	d.ground.fill_color = Color(0.62, 0.62, 0.64)
	d.ground.dirt_color = Color(0.45, 0.45, 0.48)
	var props := MoonProps.new()
	props.name = "MoonProps"
	props.lander_x = x1 + 160.0
	props.flag_x = x2 - 170.0
	props.position = Vector2(0, FLOOR_Y)
	add_back(props)
	for i in 3:
		var rock := crate(Vector2(lerpf(x1 + 400.0, x2 - 400.0, i / 2.0) + randf_range(-60, 60), FLOOR_Y - 60.0), Vector2(randf_range(44, 70), randf_range(36, 52)), Crate.Style.STONE)
		rock.position.y = FLOOR_Y - 200.0  # dropped in slowly
	for n in d.get_children():
		if n is RigidBody2D:
			(n as RigidBody2D).gravity_scale = 0.3
	for i in 2:
		var px := x1 if i == 0 else x2
		place(i, Vector2(px, FLOOR_Y), x1 - 300.0, x2 + 300.0)
		var a: Archer = d.archers[i]
		a.jump_gravity *= 0.32
		a.jump_speed *= 0.72
		a.bow.gravity *= 0.35
	# Light HUD text on the black sky.
	for path in ["HUD/P1Name", "HUD/P2Name", "HUD/TurnLabel"]:
		var l := d.get_node_or_null(path) as Label
		if l:
			l.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96))
	d._frame_margin = 1100.0
