@tool
class_name BrickPallet
extends Crate
## A heavy hanging load (a pallet of bricks, a chandelier, a sandbag, an
## icicle, a rock, a beehive): arrows can't break it. It starts hanging
## (frozen), from a CraneRope or on its own; once dropped it hurts any archer
## it lands on - a lot - then falls on through them, and smashes the first
## PlatformDeck it hits fast enough.

enum Look { BRICKS, CHANDELIER, SANDBAG, ICICLE, ROCK, HIVE, NONE }

@export var look := Look.BRICKS:
	set(v):
		look = v
		queue_redraw()
## Drops when an arrow hits it (icicles, rocks hanging by themselves).
@export var drop_when_shot := false
## Breaks into pieces when it lands (icicles, chandeliers).
@export var shatter_on_land := false

## Faster than this (px/s) into a deck smashes it.
@export var smash_speed := 300.0
## Damage when a falling pallet lands on an archer: min_crush, up to max_hurt
## for a long fall.
@export var min_crush := 40.0
@export var brick_color := Color(0.72, 0.3, 0.22)
@export var mortar_color := Color(0.85, 0.8, 0.72)

var hanging := true
var _smashed_deck := false
var _landed := false


func _init() -> void:
	size = Vector2(100, 60)
	density = 6.0
	hits_to_break = 1000000
	hurt_speed = 60.0
	max_hurt = 60.0


func _ready() -> void:
	super()
	if hanging and not Engine.is_editor_hint():
		freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
		freeze = true


## Lets go: the pallet falls.
func drop() -> void:
	if not hanging:
		return
	hanging = false
	freeze = false
	sleeping = false


func on_arrow_hit(arrow: Arrow, point: Vector2) -> void:
	if hanging:
		if drop_when_shot:
			arrow.stick_on_hit = false
			drop()
		return
	apply_impulse(arrow.velocity * arrow_mass, point - global_position)


func _on_body_entered(body: Node) -> void:
	var speed := maxf(linear_velocity.length(), _prev_velocity.length())
	if body is PlatformDeck and not _smashed_deck and speed >= smash_speed:
		_smashed_deck = true
		(body as PlatformDeck).smash.call_deferred()
		linear_velocity = _prev_velocity * 0.5  # crashes on through
		return
	var archer := body.get_parent() as Archer
	if archer:
		if hanging or archer.dead or speed < hurt_speed:
			return
		archer.health.damage(roundf(clampf(min_crush + speed / 40.0, min_crush, max_hurt)), self)
		# Don't come to rest on their head: fall on through.
		add_collision_exception_with(body)
		linear_velocity = _prev_velocity * 0.8
		return
	super(body)
	if not hanging and not _landed and speed > 150.0:
		_landed = true
		if look == Look.HIVE:
			var swarm := Swarm.new()
			get_parent().add_child(swarm)
			swarm.global_position = global_position
		if shatter_on_land:
			_broken = true
			shatter.call_deferred()


func _debris_colors() -> Array[Color]:
	match look:
		Look.ICICLE:
			return [Color(0.8, 0.92, 1.0), Color(0.6, 0.8, 0.95)]
		Look.CHANDELIER:
			return [Color(0.95, 0.8, 0.3), Color(0.9, 0.95, 1.0)]
		Look.ROCK:
			return [Color(0.5, 0.45, 0.4), Color(0.4, 0.36, 0.32)]
	return [wood_color, plank_color]


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	match look:
		Look.NONE:
			return  # drawn by its owner (a water tower's tank)
		Look.CHANDELIER:
			var gold := Color(0.92, 0.74, 0.25)
			draw_line(Vector2(0, r.position.y), Vector2(0, r.end.y - 10), edge_color, 6.0)
			draw_line(Vector2(0, r.position.y), Vector2(0, r.end.y - 10), gold, 3.0)
			var arm := PackedVector2Array()
			for i in 9:
				var t := i / 8.0
				arm.append(Vector2(lerpf(r.position.x, r.end.x, t), r.end.y - 14 + sin(t * PI) * 10.0))
			draw_polyline(arm, edge_color, 8.0)
			draw_polyline(arm, gold, 4.0)
			for x in [r.position.x + 4, -size.x * 0.25, size.x * 0.25, r.end.x - 4, 0.0]:
				var top := Vector2(x, r.end.y - 30)
				draw_rect(Rect2(top.x - 4, top.y, 8, 14), Color(0.98, 0.96, 0.9))
				draw_circle(top + Vector2(0, -6), 5.0, Color(1.0, 0.8, 0.3, 0.9))
			for x in [-size.x * 0.35, -size.x * 0.12, size.x * 0.12, size.x * 0.35]:
				draw_line(Vector2(x, r.end.y - 6), Vector2(x, r.end.y + 6), Color(0.8, 0.92, 1.0), 4.0)
			return
		Look.SANDBAG:
			var bag := PackedVector2Array([Vector2(-size.x * 0.25, r.position.y), Vector2(size.x * 0.25, r.position.y),
				Vector2(r.end.x, r.end.y - 10), Vector2(r.end.x - 6, r.end.y), Vector2(r.position.x + 6, r.end.y), Vector2(r.position.x, r.end.y - 10)])
			draw_colored_polygon(bag, Color(0.78, 0.68, 0.48))
			bag.append(bag[0])
			draw_polyline(bag, edge_color, 4.0)
			draw_string(ThemeDB.fallback_font, Vector2(r.position.x, 10), "100", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.35, 0.28, 0.18))
			return
		Look.ICICLE:
			var ice := PackedVector2Array([Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(size.x * 0.1, r.end.y)])
			draw_colored_polygon(ice, Color(0.8, 0.93, 1.0, 0.95))
			ice.append(ice[0])
			draw_polyline(ice, Color(0.3, 0.5, 0.7), 3.0)
			draw_line(Vector2(r.position.x + 5, r.position.y + 4), Vector2(0, r.end.y - 20), Color(1, 1, 1, 0.9), 2.5)
			return
		Look.ROCK:
			var rock := PackedVector2Array()
			for i in 9:
				var a := i / 9.0 * TAU
				rock.append(Vector2(cos(a) * size.x * 0.5, sin(a) * size.y * 0.5) * (0.85 + 0.15 * sin(i * 2.7)))
			draw_colored_polygon(rock, Color(0.5, 0.45, 0.4))
			rock.append(rock[0])
			draw_polyline(rock, edge_color, 4.0)
			draw_line(Vector2(-10, -6), Vector2(8, 4), Color(0.38, 0.34, 0.3), 3.0)
			return
		Look.HIVE:
			for i in 4:
				var w := size.x * (0.55 + 0.45 * sin((i + 0.5) / 4.0 * PI))
				var rr := Rect2(-w * 0.5, r.position.y + i * size.y / 4.0, w, size.y / 4.0 + 2.0)
				draw_rect(rr, Color(0.9, 0.7, 0.25))
				draw_rect(rr, edge_color, false, 3.0)
			draw_circle(Vector2(0, r.end.y - 10), 6.0, edge_color)
			return
	# Pallet boards at the bottom.
	var board := Rect2(r.position.x, r.end.y - 12.0, r.size.x, 12.0)
	draw_rect(board, wood_color)
	draw_rect(board, edge_color, false, 3.0)
	# Bricks above, in offset rows.
	var stack := Rect2(r.position.x + 4.0, r.position.y, r.size.x - 8.0, r.size.y - 12.0)
	draw_rect(stack, mortar_color)
	var rows := 3
	var rh := stack.size.y / rows
	for row in rows:
		var y := stack.position.y + row * rh
		var bw := stack.size.x / 4.0
		var x := stack.position.x - (bw * 0.5 if row % 2 == 1 else 0.0)
		while x < stack.end.x:
			var b := Rect2(maxf(x, stack.position.x) + 1.5, y + 1.5, minf(x + bw, stack.end.x) - maxf(x, stack.position.x) - 3.0, rh - 3.0)
			if b.size.x > 2.0:
				draw_rect(b, brick_color if (row + int(x)) % 3 != 0 else brick_color.darkened(0.12))
			x += bw
	draw_rect(stack, edge_color, false, 3.0)
	# Strap.
	draw_line(Vector2(0, r.position.y), Vector2(0, r.end.y - 12.0), Color(0.2, 0.2, 0.22), 4.0)
