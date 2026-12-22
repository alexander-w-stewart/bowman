@tool
class_name PlatformDeck
extends StaticBody2D
## A raised wooden walkway on posts: a solid deck (layer 1, so archers stand
## on it, boxes rest on it and arrows stick in it) with a rail along the back.
## Origin = top middle of the deck; posts go down `post_length` to the floor.

enum Look { WOOD, STONE, ICE, BRANCH, CIRCUS, SHELF, NEST, BALCONY, ROCK }

## WOOD: scaffold on posts. STONE/ROCK: a solid ledge. ICE: an ice shelf.
## BRANCH: a treehouse floor on a branch. CIRCUS: striped posts. SHELF: the
## top of a bookcase reaching down to the floor. NEST: a crow's nest basket.
## BALCONY: a balcony with balusters, no posts.
@export var look := Look.WOOD:
	set(v):
		look = v
		queue_redraw()
@export var width := 420.0:
	set(v):
		width = v
		_rebuild()
@export var thickness := 22.0:
	set(v):
		thickness = v
		_rebuild()
@export var post_length := 260.0:
	set(v):
		post_length = v
		queue_redraw()
@export var wood_color := Color(0.62, 0.44, 0.25)
@export var dark_wood_color := Color(0.45, 0.3, 0.17)
@export var edge_color := Color(0.08, 0.08, 0.1)

var _shape: CollisionShape2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape, false, Node.INTERNAL_MODE_FRONT)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, thickness)
	_shape.shape = rect
	_shape.position = Vector2(0, thickness * 0.5)


## Breaks the deck into falling planks (e.g. a dropped load crashing through).
func smash() -> void:
	var parent := get_parent()
	if parent == null or is_queued_for_deletion():
		return
	HitSpark.spawn(parent, global_position, wood_color, 24)
	var n := maxi(4, int(width / 50.0))
	for i in n:
		var piece := CratePlank.new()
		piece.length = randf_range(40.0, 80.0)
		piece.thickness = 12.0
		piece.color = wood_color if i % 2 == 0 else dark_wood_color
		piece.edge_color = edge_color
		parent.add_child(piece)
		piece.global_position = global_position + Vector2(lerpf(-width * 0.45, width * 0.45, (i + 0.5) / n), thickness * 0.5)
		piece.rotation = randf_range(-0.4, 0.4)
		piece.velocity = Vector2(randf_range(-200, 200), randf_range(-260, 40))
		piece.spin = randf_range(-6, 6)
	# Wake anything resting on the deck (sleeping bodies wouldn't notice it go).
	var area := RectangleShape2D.new()
	area.size = Vector2(width + 40.0, 400.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = area
	q.transform = Transform2D(0.0, global_position + Vector2(0, -190.0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var body := hit.collider as RigidBody2D
		if body and not body.freeze:
			body.set_deferred(&"sleeping", false)
	queue_free()


func _draw() -> void:
	var l := -width * 0.5
	match look:
		Look.STONE, Look.ROCK, Look.ICE:
			var col := Color(0.6, 0.58, 0.54) if look == Look.STONE else (Color(0.46, 0.4, 0.34) if look == Look.ROCK else Color(0.74, 0.88, 0.98))
			var slab := Rect2(l, 0, width, thickness + 8.0)
			draw_rect(slab, col)
			if look == Look.STONE:
				var x := l + 40.0
				while x < -l:
					draw_line(Vector2(x, 2), Vector2(x, thickness + 6.0), col.darkened(0.2), 2.0)
					x += 40.0
			draw_rect(slab, edge_color if look != Look.ICE else Color(0.3, 0.5, 0.7), false, 3.0)
			return
		Look.NEST:
			var basket := Rect2(l, -46.0, width, 46.0 + thickness)
			draw_rect(Rect2(l, thickness - 4, width, 8), dark_wood_color)
			draw_rect(Rect2(l, -46.0, width, 46.0), Color(wood_color, 0.0))
			for x in [l, -l]:
				draw_line(Vector2(x, thickness), Vector2(x, -46.0), edge_color, 6.0)
			draw_line(Vector2(l, -46.0), Vector2(-l, -46.0), edge_color, 6.0)
			draw_line(Vector2(l, -46.0), Vector2(-l, -46.0), wood_color, 3.0)
			draw_line(Vector2(l, -20.0), Vector2(-l, -20.0), dark_wood_color, 3.0)
			draw_rect(Rect2(l, 0, width, thickness), wood_color)
			draw_rect(Rect2(l, 0, width, thickness), edge_color, false, 3.0)
			return
		Look.SHELF:
			var case := Rect2(l, 0, width, post_length)
			draw_rect(case, Color(0.4, 0.22, 0.12))
			var rows := int(post_length / 70.0)
			for i in rows:
				var y := thickness + i * 70.0
				var bx := l + 10.0
				var k := 0
				while bx < -l - 18.0:
					var bw := 10.0 + float((k * 7 + i * 3) % 9)
					var bh := 44.0 + float((k * 5 + i) % 14)
					draw_rect(Rect2(bx, y + 66.0 - bh, bw, bh), [Color(0.6, 0.2, 0.2), Color(0.2, 0.35, 0.55), Color(0.25, 0.5, 0.3), Color(0.75, 0.6, 0.25)][(k + i) % 4])
					bx += bw + 2.0
					k += 1
				draw_rect(Rect2(l, y + 66.0, width, 6.0), Color(0.3, 0.16, 0.08))
			draw_rect(case, edge_color, false, 4.0)
			draw_rect(Rect2(l - 6, 0, width + 12, thickness), Color(0.5, 0.3, 0.16))
			draw_rect(Rect2(l - 6, 0, width + 12, thickness), edge_color, false, 3.0)
			return
		Look.BRANCH:
			draw_line(Vector2(l - 30, thickness + 30), Vector2(-l + 10, thickness + 6), edge_color, 26.0)
			draw_line(Vector2(l - 30, thickness + 30), Vector2(-l + 10, thickness + 6), Color(0.42, 0.28, 0.16), 20.0)
		Look.BALCONY:
			for i in int(width / 22.0) + 1:
				var x := l + i * 22.0
				draw_line(Vector2(x, 0), Vector2(x, -56.0), edge_color, 5.0)
				draw_line(Vector2(x, 0), Vector2(x, -56.0), wood_color.lightened(0.1), 2.0)
			draw_line(Vector2(l, -56.0), Vector2(-l, -56.0), edge_color, 8.0)
			draw_line(Vector2(l, -56.0), Vector2(-l, -56.0), dark_wood_color, 4.0)
			draw_rect(Rect2(l, 0, width, thickness), wood_color)
			draw_rect(Rect2(l, 0, width, thickness), edge_color, false, 3.0)
			return
	if look == Look.BRANCH:
		var deck0 := Rect2(l, 0, width, thickness)
		draw_rect(deck0, wood_color)
		draw_rect(deck0, edge_color, false, 3.0)
		return
	# Posts and cross braces (behind, so a bit darker).
	var posts := [l + 14.0, 0.0, -l - 14.0]
	for x: float in posts:
		var r := Rect2(x - 8.0, thickness, 16.0, post_length - thickness)
		draw_rect(r, dark_wood_color if look != Look.CIRCUS else Color(0.85, 0.2, 0.2))
		draw_rect(r, edge_color, false, 3.0)
	for i in posts.size() - 1:
		var a: float = posts[i]
		var b: float = posts[i + 1]
		draw_line(Vector2(a, thickness + 10.0), Vector2(b, thickness + 90.0), edge_color, 7.0)
		draw_line(Vector2(a, thickness + 10.0), Vector2(b, thickness + 90.0), dark_wood_color, 3.0)
	# Back rail.
	for x: float in posts:
		draw_line(Vector2(x, 0), Vector2(x, -70.0), edge_color, 6.0)
	draw_line(Vector2(l, -70.0), Vector2(-l, -70.0), edge_color, 8.0)
	draw_line(Vector2(l, -70.0), Vector2(-l, -70.0), dark_wood_color, 4.0)
	# Deck: planks seen edge-on.
	var deck := Rect2(l, 0, width, thickness)
	draw_rect(deck, wood_color)
	var x := l + 60.0
	while x < -l:
		draw_line(Vector2(x, 2), Vector2(x, thickness - 2), dark_wood_color, 2.0)
		x += 60.0
	draw_rect(deck, edge_color, false, 3.0)
