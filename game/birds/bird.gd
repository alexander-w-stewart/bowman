@tool
class_name Bird
extends Node2D
## A flapping stick bird. Fly it with `direction`; shoot it via its Hurtbox.

signal shot_down(bird: Bird, points: int, source: Node)
signal escaped(bird: Bird)

enum Flight { STRAIGHT, WAVE, SWOOP }

@export var speed := 230.0
@export var points := 100
@export var flight: Flight = Flight.WAVE
## Vertical movement size for WAVE and SWOOP.
@export var amplitude := 50.0
@export var frequency := 1.2

@export_group("Look")
@export var wingspan := 38.0:
	set(v):
		wingspan = v
		queue_redraw()
@export var body_length := 26.0:
	set(v):
		body_length = v
		queue_redraw()
@export var color := Color(0.08, 0.08, 0.1):
	set(v):
		color = v
		queue_redraw()
@export var beak_color := Color(0.95, 0.65, 0.1)
@export var line_width := 4.5
@export var flap_speed := 9.0
@export var fall_gravity := 1100.0

## 1 = flying right, -1 = flying left.
var direction := 1:
	set(v):
		direction = -1 if v < 0 else 1
		scale.x = direction
var dead := false
var _t := 0.0
var _base_y := 0.0
var _fall_velocity := Vector2.ZERO
var _spin := 0.0

@onready var health: HealthComponent = $Health
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	_t = randf() * 10.0
	if Engine.is_editor_hint():
		return
	_base_y = position.y
	health.died.connect(_on_died)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if Engine.is_editor_hint():
		return
	if dead:
		_fall_velocity.y += fall_gravity * delta
		position += _fall_velocity * delta
		rotation += _spin * delta
		if position.y > 3000.0:
			queue_free()
		return
	position.x += speed * direction * delta
	match flight:
		Flight.WAVE:
			position.y = _base_y + sin(_t * TAU * frequency * 0.5) * amplitude
		Flight.SWOOP:
			position.y = _base_y + pow(absf(sin(_t * frequency * 0.9)), 6.0) * amplitude * 3.0
		_:
			position.y = _base_y
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	if (direction > 0 and position.x > view.end.x + 200.0) or (direction < 0 and position.x < view.position.x - 200.0):
		escaped.emit(self)
		queue_free()


func _on_died(source: Node) -> void:
	dead = true
	_fall_velocity = Vector2(speed * direction * 0.3, -150)
	_spin = randf_range(4.0, 8.0) * direction
	hurtbox.set_deferred("collision_layer", 0)
	shot_down.emit(self, points, source)


func _draw() -> void:
	var flap := sin(_t * flap_speed) if not dead else -0.7
	var half := body_length * 0.5
	var w := line_width
	# Body, head and beak (flying right in local space; scale.x flips it).
	StickStroke.segment(self, Vector2(-half, 0), Vector2(half, -2), w, color)
	draw_circle(Vector2(half + 4, -5), w * 1.3, color, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(half + 7, -7), Vector2(half + 17, -3), Vector2(half + 7, -2)]), beak_color)
	# Tail.
	StickStroke.segment(self, Vector2(-half, 0), Vector2(-half - 10, -6), w * 0.8, color)
	StickStroke.segment(self, Vector2(-half, 0), Vector2(-half - 10, 5), w * 0.8, color)
	# Wings: shoulder -> elbow -> tip, flapping.
	var shoulder := Vector2(2, -2)
	var elbow := shoulder + Vector2(-wingspan * 0.2, -wingspan * 0.45 * flap)
	var tip := elbow + Vector2(-wingspan * 0.35, -wingspan * 0.4 * (flap * 0.6 + 0.3))
	if dead:
		elbow = shoulder + Vector2(-8, 14)
		tip = elbow + Vector2(-10, 10)
	StickStroke.polyline(self, PackedVector2Array([shoulder, elbow, tip]), w, color)
	if dead:
		# Crossed-out eye.
		var e := Vector2(half + 5, -7)
		draw_line(e + Vector2(-3, -3), e + Vector2(3, 3), Color.WHITE, 1.5)
		draw_line(e + Vector2(-3, 3), e + Vector2(3, -3), Color.WHITE, 1.5)
	else:
		draw_circle(Vector2(half + 5, -7), 1.8, Color.WHITE)
