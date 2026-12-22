@tool
class_name Ship
extends MovingPlatform
## A sailing ship rocking on the waves: a solid deck you can walk on (it
## carries you as it moves), a mast with a sail and a crow's nest reached by a
## rope ladder (children added by the level). Origin = middle of the deck top.
## The bow points along `facing`.

@export var length := 620.0:
	set(v):
		length = v
		_rebuild()
@export var facing := 1:
	set(v):
		facing = v
		queue_redraw()
@export var bob := 10.0
@export var roll_deg := 2.5
@export var period := 4.2
@export var phase := 0.0
@export var mast_height := 470.0
@export var hull_color := Color(0.45, 0.28, 0.16)
@export var deck_color := Color(0.66, 0.48, 0.28)
@export var sail_color := Color(0.96, 0.94, 0.86)
@export var trim_color := Color(0.75, 0.2, 0.18)
@export var edge_color := Color(0.08, 0.08, 0.1)
## The sail is down (shot to shreds): furled on the yard.
@export var sail_down := false:
	set(v):
		sail_down = v
		queue_redraw()

var _deck: CollisionShape2D
var _bulwarks: Array[CollisionShape2D] = []


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rebuild()
	if not Engine.is_editor_hint():
		super()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	super(delta)


func _pose(t: float) -> Transform2D:
	var w := t / period * TAU + phase
	return Transform2D(deg_to_rad(roll_deg) * sin(w), Vector2(0, bob * sin(w * 1.3 + 0.7)))


func _rebuild() -> void:
	queue_redraw()
	if not is_inside_tree():
		return
	if _deck == null:
		_deck = CollisionShape2D.new()
		add_child(_deck, false, Node.INTERNAL_MODE_FRONT)
		for i in 2:
			var b := CollisionShape2D.new()
			add_child(b, false, Node.INTERNAL_MODE_FRONT)
			_bulwarks.append(b)
	var r := RectangleShape2D.new()
	r.size = Vector2(length, 40)
	_deck.shape = r
	_deck.position = Vector2(0, 20)
	# Low walls at bow and stern keep crates (and archers) on board.
	for i in 2:
		var s := RectangleShape2D.new()
		s.size = Vector2(16, 60)
		_bulwarks[i].shape = s
		_bulwarks[i].position = Vector2((-1 if i == 0 else 1) * (length * 0.5 + 8.0), -20)


func _draw() -> void:
	var h := length * 0.5
	var f := float(facing)
	# Hull.
	var hull := PackedVector2Array([Vector2(-h - (70.0 if f < 0 else 20.0), -50), Vector2(h + (70.0 if f > 0 else 20.0), -50),
		Vector2(h - 30, 150), Vector2(-h + 30, 150)])
	draw_colored_polygon(hull, hull_color)
	for y in [20.0, 70.0, 115.0]:
		draw_line(Vector2(-h + 10, y), Vector2(h - 10, y), hull_color.darkened(0.25), 3.0)
	draw_line(Vector2(-h - 10, -30), Vector2(h + 10, -30), trim_color, 8.0)
	var outline := hull.duplicate()
	outline.append(hull[0])
	draw_polyline(outline, edge_color, 5.0)
	# Deck line.
	draw_rect(Rect2(-h, -4, length, 10), deck_color)
	draw_line(Vector2(-h, 0), Vector2(h, 0), edge_color, 4.0)
	# Mast and sail.
	var mx := -f * length * 0.12
	draw_line(Vector2(mx, 0), Vector2(mx, -mast_height - 40), edge_color, 14.0)
	draw_line(Vector2(mx, 0), Vector2(mx, -mast_height - 40), Color(0.5, 0.33, 0.18), 8.0)
	if sail_down:
		var bundle := Rect2(mx - 150, -mast_height + 66, 300, 26)
		draw_rect(bundle, sail_color.darkened(0.1))
		for k in 5:
			draw_line(Vector2(mx - 120 + k * 60, bundle.position.y), Vector2(mx - 120 + k * 60, bundle.end.y), edge_color, 2.0)
		draw_rect(bundle, edge_color, false, 3.0)
	else:
		var sail := PackedVector2Array([Vector2(mx - 150, -mast_height + 70), Vector2(mx + 150, -mast_height + 70),
			Vector2(mx + 170, -200), Vector2(mx - 170, -200)])
		draw_colored_polygon(sail, sail_color)
		sail.append(sail[0])
		draw_polyline(sail, edge_color, 3.0)
	draw_line(Vector2(mx - 160, -mast_height + 70), Vector2(mx + 160, -mast_height + 70), Color(0.5, 0.33, 0.18), 6.0)
	# Flag.
	draw_colored_polygon(PackedVector2Array([Vector2(mx, -mast_height - 40), Vector2(mx + 60 * f, -mast_height - 26), Vector2(mx, -mast_height - 12)]), trim_color)
