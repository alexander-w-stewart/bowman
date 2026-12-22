class_name Blast
extends Node2D
## An explosion: a flash ring that grows and fades, plus sparks and smoke.
## Purely visual; use Blast.explode() for the effect on the world.

@export var radius := 200.0
@export var duration := 0.45

var _age := 0.0


static func spawn(parent: Node, at: Vector2, r: float) -> Blast:
	var b := Blast.new()
	b.radius = r
	b.z_index = 6
	parent.add_child(b)
	b.global_position = at
	HitSpark.spawn(parent, at, Color(1.0, 0.6, 0.15), 30)
	HitSpark.spawn(parent, at, Color(0.3, 0.3, 0.3), 20)
	return b


## Explosion at `at`: pushes loose bodies, cracks blocks, sets off other
## kegs, hurts and throws archers. Damage falls off with distance.
static func explode(tree: SceneTree, world: World2D, parent: Node, at: Vector2, r: float, max_damage: float, source: Node) -> void:
	spawn(parent, at, r)
	var shape := CircleShape2D.new()
	shape.radius = r
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, at)
	q.collision_mask = 1 | 4 | 16
	var seen := {}
	for hit in world.direct_space_state.intersect_shape(q, 64):
		var c: Object = hit.collider
		if c == null or seen.has(c) or c == source:
			continue
		seen[c] = true
		var body := c as Node2D
		var off := body.global_position - at
		var k := clampf(1.0 - off.length() / r, 0.15, 1.0)
		if c is ExplosiveKeg:
			(c as ExplosiveKeg).ignite(0.12)
		elif c is Crate:
			var crate := c as Crate
			if crate.anchored or crate.freeze:
				crate.hits += 2 if k > 0.5 else 1
				crate.queue_redraw()
				if crate.hits >= crate.hits_to_break and not crate.is_queued_for_deletion():
					crate.shatter.call_deferred()
			else:
				crate.apply_central_impulse(off.normalized() * 900.0 * k * crate.mass)
		elif c is RigidBody2D:
			(c as RigidBody2D).apply_central_impulse(off.normalized() * 600.0 * k)
		elif body.get_parent() is Archer:
			var archer := body.get_parent() as Archer
			if archer.dead:
				continue
			archer.health.damage(roundf(max_damage * k), source)
			archer.knockback(Vector2(signf(off.x if absf(off.x) > 1.0 else 1.0) * 700.0 * k, -500.0 * k))


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= duration:
		queue_free()


func _draw() -> void:
	var t := _age / duration
	var r := radius * (0.3 + 0.7 * t)
	draw_circle(Vector2.ZERO, r, Color(1.0, 0.75, 0.3, 0.55 * (1.0 - t)))
	draw_circle(Vector2.ZERO, r * 0.6, Color(1.0, 0.95, 0.7, 0.8 * (1.0 - t)))
	draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(0.3, 0.2, 0.1, 0.6 * (1.0 - t)), 6.0)
