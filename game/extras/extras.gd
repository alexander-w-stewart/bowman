class_name Extras
extends Node
## Easter eggs that work on every level, added by the Duel and Hunt scenes:
## - Golden arrow: now and then a box hides one. Break the box, walk over the
##   arrow: your next shot flies dead straight and does double damage.
## - Robin Hood: an arrow that lands right on another stuck arrow splits it.
## - Shoot the sun three times: it puts on sunglasses and the sky turns to sunset.
## - Headshots knock the headband off; whoever walks over it takes it (the
##   owner gets it back, anyone else wears it as a trophy).
## - Taunt (tap down twice): get shot mid-taunt and it costs 5 more. Taunt at
##   each other (or at the computer, which may answer) and it's a dance-off.
## - Party mode (Konami code in the lobby): party hats, confetti arrows.

## Chance that a match hides a golden arrow in one of its loose boxes.
const PRIZE_CHANCE := 0.35

var scene: Node2D
var archers: Array[Archer] = []
var fx: Node2D
var camera: ShakeCamera
var backdrop: Backdrop
## False indoors (no sun to shoot).
var sun_visible := true

var sun_hits := 0
var sun_done := false
var prize: Crate
var _taunt_at := {}
var _dancing := false
var _trail_t := 0.0
var _glint_t := 0.0


func setup(scene_: Node2D, archers_: Array[Archer], fx_: Node2D, camera_: ShakeCamera, backdrop_: Backdrop, sun_ok: bool) -> void:
	scene = scene_
	archers = archers_
	fx = fx_
	camera = camera_
	backdrop = backdrop_
	sun_visible = sun_ok
	for a in archers:
		a.fired.connect(_on_fired.bind(a))
		a.arrow_finished.connect(_on_arrow_finished)
		a.damaged.connect(_on_damaged.bind(a))
		a.taunted.connect(_on_taunted.bind(a))
		if Game.party:
			a.figure.hat = &"party"
	_hide_prize()


## Picks a loose box to hide the golden arrow in (sometimes none).
func _hide_prize() -> void:
	if randf() > PRIZE_CHANCE:
		return
	var styles := [Crate.Style.WOOD, Crate.Style.BARREL, Crate.Style.FRUIT, Crate.Style.BOOKS]
	var boxes := scene.get_children().filter(func(n: Node) -> bool:
		return n is Crate and not (n is ExplosiveKeg) and not (n as Crate).anchored and (n as Crate).style in styles)
	if boxes.is_empty():
		return
	prize = boxes.pick_random()
	prize.set_meta(&"prize", true)
	prize.broken.connect(func(c: Crate) -> void:
		var p := Pickup.new()
		p.kind = Pickup.Kind.GOLDEN_ARROW
		scene.add_child(p)
		p.global_position = c.global_position
		p.velocity = Vector2(randf_range(-80, 80), -350)
		p.picked.connect(_on_golden_picked))


func _on_golden_picked(by: Archer) -> void:
	by.set_meta(&"golden_shots", int(by.get_meta(&"golden_shots", 0)) + 1)
	FloatingText.spawn(fx, by.head_point() + Vector2(0, -40), "GOLDEN ARROW!", Color(1.0, 0.85, 0.25), 46)
	HitSpark.spawn(fx, by.head_point(), Color(1.0, 0.85, 0.3), 20)


func _on_fired(arrow: Arrow, a: Archer) -> void:
	var golden := int(a.get_meta(&"golden_shots", 0))
	if golden > 0:
		a.set_meta(&"golden_shots", golden - 1)
		arrow.golden = true
		arrow.damage *= 2.0


func _process(delta: float) -> void:
	_check_sun()
	if Game.party:
		_trail_t += delta
		if _trail_t >= 0.05:
			_trail_t = 0.0
			for n in get_tree().get_nodes_in_group(&"arrows"):
				if (n as Arrow).flying:
					Confetti.spawn(fx, (n as Arrow).global_position, 2, 60.0)
	if is_instance_valid(prize):
		_glint_t += delta
		if _glint_t > 3.5:
			# A faint golden glint gives the hiding place away to sharp eyes.
			_glint_t = 0.0
			HitSpark.spawn(fx, prize.global_position + Vector2(randf_range(-0.3, 0.3) * prize.size.x, -prize.size.y * 0.3), Color(1.0, 0.85, 0.3), 3)


# --- Robin Hood ------------------------------------------------------------

func _on_arrow_finished(arrow: Arrow) -> void:
	if not is_instance_valid(arrow) or arrow.flying or arrow.hit_target == null or arrow.hit_target is Hurtbox:
		return
	for n in get_tree().get_nodes_in_group(&"arrows"):
		var other := n as Arrow
		if other == arrow or other.flying or other.is_queued_for_deletion():
			continue
		if other.global_position.distance_to(arrow.global_position) < 16.0:
			_robin_hood(arrow, other)
			return


func _robin_hood(arrow: Arrow, split: Arrow) -> void:
	FloatingText.spawn(fx, arrow.global_position + Vector2(0, -50), "ROBIN HOOD!", Color(0.4, 0.9, 0.35), 52)
	HitSpark.spawn(fx, arrow.global_position, Color(0.85, 0.7, 0.4), 14)
	camera.shake(0.2)
	# The old arrow splits in two down its length.
	for side in [-1.0, 1.0]:
		var half := CratePlank.new()
		half.length = split.length * 0.9
		half.thickness = 4.0
		half.color = split.shaft_color
		scene.add_child(half)
		half.global_position = split.global_position - Vector2.from_angle(split.global_rotation) * split.length * 0.5
		half.rotation = split.global_rotation + side * 0.15
		half.velocity = Vector2(side * 120.0, -260.0)
		half.spin = side * 6.0
	split.queue_free()


# --- The sun -----------------------------------------------------------------

func _check_sun() -> void:
	if sun_done or not sun_visible or backdrop == null or not backdrop.is_visible_in_tree():
		return
	var to_sky := backdrop.get_global_transform_with_canvas().affine_inverse()
	for n in get_tree().get_nodes_in_group(&"arrows"):
		var arrow := n as Arrow
		if not arrow.flying or arrow.has_meta(&"sun"):
			continue
		var p := to_sky * arrow.get_global_transform_with_canvas().origin
		if p.distance_to(backdrop.sun_position) > 56.0:
			continue
		arrow.set_meta(&"sun", true)
		sun_hits += 1
		HitSpark.spawn(fx, arrow.global_position, Color(1.0, 0.9, 0.4), 10)
		if sun_hits >= 3:
			_sun_cool()
			return


func _sun_cool() -> void:
	sun_done = true
	backdrop.sunglasses = true
	var t := backdrop.create_tween().set_parallel()
	t.tween_property(backdrop, "sky_top", Color(0.32, 0.24, 0.48), 4.0)
	t.tween_property(backdrop, "sky_bottom", Color(1.0, 0.62, 0.38), 4.0)
	t.tween_property(backdrop, "far_hills", backdrop.far_hills.darkened(0.3), 4.0)
	t.tween_property(backdrop, "near_hills", backdrop.near_hills.darkened(0.35), 4.0)
	var mid := Vector2.ZERO
	for a in archers:
		mid += a.global_position / archers.size()
	FloatingText.spawn(fx, mid + Vector2(0, -420), "The sun has had enough.", Color(1.0, 0.85, 0.4), 44)


# --- Headbands and taunts ---------------------------------------------------

func _on_damaged(_amount: float, source: Node, a: Archer) -> void:
	if not is_instance_valid(a):
		return
	var arrow := source as Arrow
	if arrow and a.taunting and not a.has_meta(&"taunt_penalty"):
		a.set_meta(&"taunt_penalty", true)
		a.health.damage(5.0, source)
		FloatingText.spawn(fx, a.head_point() + Vector2(0, -90), "CAUGHT TAUNTING!", Color(1.0, 0.6, 0.2), 40)
		a.remove_meta(&"taunt_penalty")
	var head := arrow != null and arrow.hit_target is Hurtbox and (arrow.hit_target as Hurtbox).part == &"head"
	if head and a.figure.show_headband:
		a.figure.show_headband = false
		var band := Pickup.new()
		band.kind = Pickup.Kind.HEADBAND
		band.color = a.team_color
		scene.add_child(band)
		band.global_position = a.head_point()
		band.velocity = arrow.velocity.normalized() * 220.0 + Vector2(0, -380)
		band.picked.connect(_on_band_picked.bind(a))


func _on_band_picked(by: Archer, owner: Archer) -> void:
	if by == owner:
		by.figure.show_headband = true
		FloatingText.spawn(fx, by.head_point() + Vector2(0, -50), "Got it back!", by.team_color.lightened(0.4), 36)
	else:
		by.figure.trophy_bands.append(owner.team_color if is_instance_valid(owner) else Color.WHITE)
		by.figure.queue_redraw()
		FloatingText.spawn(fx, by.head_point() + Vector2(0, -50), "TROPHY!", Color(1.0, 0.85, 0.3), 40)


func _on_taunted(a: Archer) -> void:
	if _dancing:
		return
	var now := Time.get_ticks_msec() / 1000.0
	_taunt_at[a] = now
	for other in archers:
		if other == a or not is_instance_valid(other) or other.dead:
			continue
		if absf(other.global_position.x - a.global_position.x) > 800.0:
			continue
		if now - float(_taunt_at.get(other, -10.0)) < 2.0:
			_dance_off()
			return
		if other.control == Archer.Controller.AI and not other.taunting and randf() < 0.6:
			# The computer answers in kind...
			await get_tree().create_timer(0.5, false).timeout
			if is_instance_valid(other) and not other.dead and not _dancing:
				other.taunt(other.taunt_time)


func _dance_off() -> void:
	_dancing = true
	var mid := Vector2.ZERO
	for a in archers:
		mid += a.global_position / archers.size()
	FloatingText.spawn(fx, mid + Vector2(0, -380), "DANCE-OFF!", Color(1.0, 0.5, 0.9), 60)
	for a in archers:
		if not a.dead:
			Confetti.spawn(fx, a.head_point() + Vector2(0, -40), 30, 420.0)
			a.taunt(2.5)
	await get_tree().create_timer(2.6, false).timeout
	_dancing = false
