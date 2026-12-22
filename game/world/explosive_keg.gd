@tool
class_name ExplosiveKeg
extends Crate
## A gunpowder keg (or a TNT crate): one arrow and it blows up, throwing
## boxes and archers about and setting off kegs nearby.

@export var blast_radius := 210.0
@export var blast_damage := 35.0
## Draw as a red TNT crate instead of a keg.
@export var tnt := false

var _lit := false


func _init() -> void:
	size = Vector2(46, 56)
	hits_to_break = 1
	density = 1.2


func on_arrow_hit(arrow: Arrow, _point: Vector2) -> void:
	arrow.stick_on_hit = false
	ignite(0.0)


## Explodes after `delay` seconds (chain reactions wait a moment).
func ignite(delay: float) -> void:
	if _lit:
		return
	_lit = true
	_broken = true
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
	if not is_inside_tree():
		return
	var parent := get_parent()
	var at := global_position
	var world := get_world_2d()
	var tree := get_tree()
	collision_layer = 0
	queue_free()
	Blast.explode(tree, world, parent, at, blast_radius, blast_damage, self)
	var cam := tree.get_first_node_in_group(&"shake_camera")
	if cam and cam.has_method(&"shake"):
		cam.call(&"shake", 0.6)


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	if tnt:
		draw_rect(r, Color(0.78, 0.15, 0.12))
		draw_rect(Rect2(r.position.x, -8, size.x, 16), Color(0.95, 0.9, 0.8))
		draw_string(ThemeDB.fallback_font, Vector2(r.position.x + 4, 6), "TNT", HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 15, Color(0.6, 0.1, 0.1))
		draw_rect(r, edge_color, false, 4.0)
		return
	var body := r.grow_individual(-size.x * 0.05, 0, -size.x * 0.05, 0)
	draw_rect(body, Color(0.45, 0.28, 0.16))
	for y in [-0.32, 0.32]:
		draw_line(Vector2(body.position.x, y * size.y), Vector2(body.end.x, y * size.y), Color(0.25, 0.25, 0.28), 5.0)
	# Skull-ish powder mark.
	draw_circle(Vector2(0, -2), size.x * 0.18, Color(0.95, 0.9, 0.8))
	draw_circle(Vector2(-4, -4), 2.5, edge_color)
	draw_circle(Vector2(4, -4), 2.5, edge_color)
	draw_rect(body, edge_color, false, 4.0)
	# Fuse.
	draw_line(Vector2(0, r.position.y), Vector2(6, r.position.y - 10), Color(0.3, 0.25, 0.2), 3.0)
	draw_circle(Vector2(6, r.position.y - 10), 3.0, Color(1.0, 0.6, 0.1))
