class_name HayCart
extends Crate
## A cart piled with hay. Shoot it and it rolls. Climb in and crouch: the hay
## hides you, and the computer can't find you to aim at (Archer meta "hidden").

var _hay: Node2D
var _rustle := 0.0


func _init() -> void:
	size = Vector2(130, 44)
	friction = 0.06
	arrow_mass = 0.55
	hits_to_break = 6
	density = 1.2


func _ready() -> void:
	super()
	_hay = Node2D.new()
	_hay.z_as_relative = false
	_hay.z_index = 3
	add_child(_hay)
	_hay.draw.connect(_draw_hay)


func _physics_process(delta: float) -> void:
	super(delta)
	_rustle = maxf(0.0, _rustle - delta)
	for n in get_tree().get_nodes_in_group(&"archers"):
		var a := n as Archer
		if a == null:
			continue
		var inside := not a.dead and a.crouching and a.floor_body == self
		if inside and not a.get_meta(&"hidden", false):
			a.set_meta(&"hidden", true)
			a.set_meta(&"hidden_by", self)
			_rustle = 0.4
		elif not inside and a.has_meta(&"hidden_by") and a.get_meta(&"hidden_by") == self:
			a.remove_meta(&"hidden")
			a.remove_meta(&"hidden_by")
			_rustle = 0.4
	_hay.queue_redraw()


func _draw() -> void:
	var r := Rect2(-size * 0.5, size)
	var edge := edge_color
	var bed := Rect2(r.position.x, r.position.y, size.x, size.y * 0.62)
	draw_rect(bed, wood_color)
	for x in [-0.25, 0.25]:
		draw_line(Vector2(x * size.x, bed.position.y + 3), Vector2(x * size.x, bed.end.y - 3), plank_color, 3.0)
	draw_rect(bed, edge, false, 4.0)
	for x in [-0.3, 0.3]:
		var c := Vector2(x * size.x, r.end.y - size.y * 0.2)
		draw_circle(c, size.y * 0.24, edge)
		draw_circle(c, size.y * 0.17, Color(0.6, 0.45, 0.25))
		draw_line(c - Vector2(size.y * 0.15, 0), c + Vector2(size.y * 0.15, 0), edge, 2.0)
		draw_line(c - Vector2(0, size.y * 0.15), c + Vector2(0, size.y * 0.15), edge, 2.0)
	_draw_cracks(r)


func _draw_hay() -> void:
	var w := size.x * 0.5
	var top := -size.y * 0.5
	var wob := sin(Time.get_ticks_msec() / 40.0) * 3.0 * (_rustle / 0.4)
	var pts := PackedVector2Array([Vector2(-w + 4, top + 4)])
	for i in 7:
		var t := i / 6.0
		pts.append(Vector2(lerpf(-w + 8, w - 8, t), top - 58.0 * sin(t * PI) - 10.0 + (wob if i % 2 else -wob)))
	pts.append(Vector2(w - 4, top + 4))
	var hay := Color(0.93, 0.8, 0.38)
	_hay.draw_colored_polygon(pts, hay)
	for i in 10:
		var x := lerpf(-w + 14, w - 14, i / 9.0)
		_hay.draw_line(Vector2(x, top), Vector2(x + 6, top - 30.0 * sin(i / 9.0 * PI) - 6.0), hay.darkened(0.2), 2.0)
	pts.append(pts[0])
	_hay.draw_polyline(pts, edge_color, 3.0)
