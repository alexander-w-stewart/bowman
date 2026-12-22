class_name Lantern
extends ShootableArea
## A lantern hanging on a cord. Shoot it and it drops, smashes and sets the
## floor alight for a few seconds (which burns, and sets off kegs).
## Origin = the lantern; the cord goes up `cord` px.

@export var cord := 60.0
var _t := 0.0


func _ready() -> void:
	size = Vector2(24, 30)
	super()
	_t = randf() * 5.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	arrow.pass_through_once = true
	disable()
	var parent := get_parent()
	var f := Faller.new()
	f.look = Faller.Look.LANTERN
	f.damage = 8.0
	f.radius = 12.0
	f.spin = randf_range(-6, 6)
	parent.add_child(f)
	f.global_position = global_position
	f.velocity = Vector2(arrow.velocity.x * 0.08, -60)
	# A static callable: this lantern is gone by the time it lands.
	f.landed.connect(Lantern._burn.bind(parent))
	queue_free()


static func _burn(at: Vector2, parent: Node) -> void:
	HitSpark.spawn(parent, at, Color(1.0, 0.7, 0.2), 16)
	var fire := GroundFire.new()
	parent.add_child(fire)
	# Settle on the floor under the smash.
	var q := PhysicsRayQueryParameters2D.create(at + Vector2(0, -10), at + Vector2(0, 400), 1)
	var hit: Dictionary = (parent as Node2D).get_world_2d().direct_space_state.intersect_ray(q)
	fire.global_position = (hit.position as Vector2) if not hit.is_empty() else at


func _draw() -> void:
	var sway := sin(_t * 1.5) * 3.0
	draw_line(Vector2(0, -cord), Vector2(sway, -14), Color(0.15, 0.15, 0.15), 2.0)
	draw_circle(Vector2(sway, 0), 30.0, Color(1.0, 0.8, 0.35, 0.18 + 0.05 * sin(_t * 7.0)))
	draw_rect(Rect2(sway - 10, -14, 20, 26), Color(1.0, 0.85, 0.4))
	draw_rect(Rect2(sway - 12, -16, 24, 4), Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(sway - 12, 12, 24, 4), Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(sway - 10, -14, 20, 26), Color(0.08, 0.08, 0.1), false, 2.0)
