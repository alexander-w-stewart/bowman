class_name DuelLevel
extends RefCounted
## Base for a Duel level built in code. The duel calls build() once (after
## the archers exist, before the fight) and process(delta) every frame.
## Helpers add props behind the archers, so they draw underneath them.

const FLOOR_Y := 980.0

## The Duel scene (game/modes/duel.gd).
var d: Node2D


## Override to build the level. The camera keeps FLOOR_Y in view by default
## (d._frame_bottom); change it for a different floor.
func build() -> void:
	pass


func process(_delta: float) -> void:
	pass


## Adds `n` to the level, behind the archers (or in front, z by itself).
func add(n: Node, behind := true) -> Node:
	d.add_child(n)
	if behind:
		d.move_child(n, d.archers[0].get_index())
	return n


## Adds `n` behind everything but the sky (e.g. a building's back wall).
func add_back(n: Node) -> Node:
	d.add_child(n)
	d.move_child(n, d.ground.get_index())
	return n


## A flat floor at FLOOR_Y from x0 to x1 (extended well past both).
func flat_floor(x0: float, x1: float, fill: Color, dirt: Color) -> void:
	d.ground.surface = PackedVector2Array([Vector2(x0 - 1500.0, FLOOR_Y), Vector2(x1 + 1500.0, FLOOR_Y)])
	d.ground.fill_color = fill
	d.ground.dirt_color = dirt


func sky(top: Color, bottom: Color, far: Color, near: Color) -> void:
	var b := d.get_node_or_null("Sky/Backdrop")
	if b:
		b.sky_top = top
		b.sky_bottom = bottom
		b.far_hills = far
		b.near_hills = near


## Light HUD text with a dark outline, for levels with a dark background.
func light_hud() -> void:
	for path in ["HUD/P1Name", "HUD/P2Name", "HUD/TurnLabel"]:
		var l := d.get_node_or_null(path) as Label
		if l:
			l.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96))
			l.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.1))
			l.add_theme_constant_override("outline_size", 10)


func crate(bottom: Vector2, size: Variant, style := Crate.Style.WOOD, anchored := false, hits := 3) -> Crate:
	var c := Crate.new()
	c.size = size if size is Vector2 else Vector2(size, size)
	c.style = style
	c.anchored = anchored
	c.hits_to_break = hits
	c.position = bottom - Vector2(0, c.size.y * 0.5 + 0.5)
	c.sleeping = true
	add(c)
	return c


func keg(bottom: Vector2, tnt := false) -> ExplosiveKeg:
	var k := ExplosiveKeg.new()
	k.tnt = tnt
	if tnt:
		k.size = Vector2(50, 50)
	k.position = bottom - Vector2(0, k.size.y * 0.5 + 0.5)
	k.sleeping = true
	add(k)
	return k


## A deck from x a to x b with its top at y `top`.
func deck(deck_name: String, a: float, b: float, top: float, look := PlatformDeck.Look.WOOD, posts := 0.0) -> PlatformDeck:
	var p := PlatformDeck.new()
	p.name = deck_name
	p.look = look
	p.width = absf(b - a)
	p.post_length = posts if posts > 0.0 else FLOOR_Y - top
	p.position = Vector2((a + b) * 0.5, top)
	add(p)
	return p


func ladder(ladder_name: String, x: float, bottom: float, height: float, look := Ladder.Look.WOOD) -> Ladder:
	var l := Ladder.new()
	l.name = ladder_name
	l.look = look
	l.height = height
	l.position = Vector2(x, bottom)
	add(l)
	return l


## A heavy load hanging from a rope/chain/balloon whose top is at `top`;
## the load's bottom ends `bottom_y`. Shoot the rope to drop it.
func hanging_load(tag: String, x: float, top: float, bottom_y: float, look: int, size: Vector2, rope_look := CraneRope.Look.ROPE) -> BrickPallet:
	var item := BrickPallet.new()
	item.name = "Load" + tag
	item.look = look
	item.size = size
	item.position = Vector2(x, bottom_y - size.y * 0.5)
	add(item)
	var rope := CraneRope.new()
	rope.name = "Rope" + tag
	rope.look = rope_look
	if rope_look == CraneRope.Look.BALLOON:
		rope.hit_width = 50.0
	rope.position = Vector2(x, top)
	rope.length = bottom_y - size.y - top
	add(rope)
	d.move_child(rope, item.get_index())
	rope.load_path = rope.get_path_to(item)
	rope.cut.connect(func(_r: CraneRope) -> void: d.camera.shake(0.25))
	return item


## Puts archer `i` with feet at `pos`, walking between min_x and max_x, with
## world collision (stand on boxes, decks, climb ladders).
func place(i: int, pos: Vector2, min_x: float, max_x: float) -> void:
	var a: Archer = d.archers[i]
	a.position = pos + Vector2(0, 2)
	a.ground = d.ground
	a.enable_world_collision(16)
	a.set_move_range(minf(min_x, max_x), maxf(min_x, max_x))
