@tool
class_name BrickPallet
extends Crate
## A wooden pallet stacked with bricks: a very heavy box that arrows can't
## break. It starts hanging (frozen) from a CraneRope; once dropped it hurts
## any archer it lands on - a lot - then falls on through them, and smashes
## the first PlatformDeck it hits fast enough.

## Faster than this (px/s) into a deck smashes it.
@export var smash_speed := 300.0
## Damage when a falling pallet lands on an archer: min_crush, up to max_hurt
## for a long fall.
@export var min_crush := 40.0
@export var brick_color := Color(0.72, 0.3, 0.22)
@export var mortar_color := Color(0.85, 0.8, 0.72)

var hanging := true
var _smashed_deck := false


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


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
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
