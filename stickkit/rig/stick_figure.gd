@tool
class_name StickFigure
extends Node2D
## A stick figure drawn from a Skeleton2D of Bone2D nodes.
##
## Pose it in the editor by rotating the bones under Skeleton2D (or with the
## AnimationPlayer); every Bone2D longer than 2 px is stroked automatically, and
## the bone named `head_bone` is drawn as a circle. Add, remove or rename bones
## freely: the drawing follows the hierarchy. All bones point along their local +X
## axis, and their length is the Bone2D length (auto-calculate turned off).
##
## Flip it with `facing`. Arms and legs can be driven by code with
## solve_two_bone_ik(), which works in either facing.

signal animation_finished(anim_name: StringName)

@export_enum("Left:-1", "Right:1") var facing: int = 1:
	set(v):
		facing = -1 if v < 0 else 1
		_apply_facing()

@export_group("Look")
@export var line_color := Color(0.08, 0.08, 0.1):
	set(v):
		line_color = v
		queue_redraw()
@export_range(1.0, 24.0, 0.5) var line_width := 6.0:
	set(v):
		line_width = v
		queue_redraw()
@export_range(4.0, 48.0, 0.5) var head_radius := 14.0:
	set(v):
		head_radius = v
		queue_redraw()
@export var head_filled := true:
	set(v):
		head_filled = v
		queue_redraw()
## The bone drawn as a head circle instead of a stroke.
@export var head_bone: StringName = &"Head"
## Bones that are never drawn (for example a root bone used only as a pivot).
@export var hidden_bones: Array[StringName] = [&"Pelvis"]

@export_group("Accent")
@export var show_headband := true:
	set(v):
		show_headband = v
		queue_redraw()
@export var accent_color := Color(0.85, 0.2, 0.2):
	set(v):
		accent_color = v
		queue_redraw()

@export_group("Animation")
## Animation played on start (leave empty for none).
@export var autoplay_animation: StringName = &"idle"

var skeleton: Skeleton2D
var anim: AnimationPlayer
var _bones: Dictionary = {}


func _ready() -> void:
	skeleton = get_node_or_null("Skeleton2D") as Skeleton2D
	anim = get_node_or_null("AnimationPlayer") as AnimationPlayer
	_cache_bones()
	_apply_facing()
	if Engine.is_editor_hint():
		return
	if anim:
		anim.animation_finished.connect(func(n: StringName) -> void: animation_finished.emit(n))
		if autoplay_animation != &"" and anim.has_animation(autoplay_animation):
			anim.play(autoplay_animation)


func _process(_delta: float) -> void:
	queue_redraw()


func _apply_facing() -> void:
	if skeleton:
		skeleton.scale.x = facing
	queue_redraw()


func _cache_bones() -> void:
	_bones.clear()
	if skeleton:
		_cache_from(skeleton)


func _cache_from(node: Node) -> void:
	for c in node.get_children():
		if c is Bone2D:
			_bones[c.name] = c
			_cache_from(c)


## Returns the Bone2D with this name, or null.
func get_bone(bone_name: StringName) -> Bone2D:
	if _bones.is_empty():
		_cache_bones()
	return _bones.get(bone_name)


## Global position of the end of a bone.
func bone_tip(bone_name: StringName) -> Vector2:
	var b := get_bone(bone_name)
	if b == null:
		return global_position
	return b.global_transform * Vector2(b.get_length(), 0)


## Global position where a bone starts.
func bone_origin(bone_name: StringName) -> Vector2:
	var b := get_bone(bone_name)
	return b.global_position if b else global_position


## Rotates `upper` and `lower` so the end of `lower` reaches `target_global`
## (or points at it if out of reach). `bend` = 1 or -1 picks the elbow/knee side,
## as seen when facing right.
func solve_two_bone_ik(upper_name: StringName, lower_name: StringName, target_global: Vector2, bend: float = 1.0) -> void:
	var upper := get_bone(upper_name)
	var lower := get_bone(lower_name)
	if upper == null or lower == null or skeleton == null:
		return
	var to_skel := skeleton.global_transform.affine_inverse()
	var t := to_skel * target_global
	var parent_xf := to_skel * (upper.get_parent() as Node2D).global_transform
	var s := parent_xf * upper.position
	var a := lower.position.length()
	var b := lower.get_length()
	var d := clampf(s.distance_to(t), absf(a - b) + 0.01, a + b - 0.01)
	var theta := (t - s).angle()
	var alpha := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var gamma := acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))
	upper.rotation = theta + bend * alpha - parent_xf.get_rotation()
	lower.rotation = -bend * (PI - gamma)


## Plays an animation from the AnimationPlayer if it exists.
func play(anim_name: StringName, blend: float = 0.15) -> void:
	if anim and anim.has_animation(anim_name):
		anim.play(anim_name, blend)


func _draw() -> void:
	if skeleton == null:
		return
	var head_seg: Array = []
	for seg in StickStroke.bone_segments(skeleton, self, hidden_bones):
		var bone: Bone2D = seg[2]
		if bone.name == head_bone:
			head_seg = seg
			continue
		StickStroke.segment(self, seg[0], seg[1], line_width, line_color)
	if head_seg.is_empty():
		return
	var base: Vector2 = head_seg[0]
	var up: Vector2 = ((head_seg[1] as Vector2) - base).normalized()
	var center := base + up * head_radius
	if head_filled:
		draw_circle(center, head_radius, line_color, true, -1.0, true)
	else:
		draw_arc(center, head_radius - line_width * 0.5, 0.0, TAU, 40, line_color, line_width, true)
	if show_headband:
		_draw_headband(center, up)


func _draw_headband(center: Vector2, up: Vector2) -> void:
	var r := head_radius
	var across := up.orthogonal()
	var band := center + up * r * 0.3
	var w := maxf(line_width * 0.7, 3.0)
	var half := sqrt(maxf(r * r - (r * 0.3) * (r * 0.3), 1.0))
	StickStroke.segment(self, band - across * half, band + across * half, w, accent_color)
	# Tails flutter behind the head (opposite to facing).
	var back := Vector2(-facing, 0)
	var knot := band + back * half
	var t := 0.0 if Engine.is_editor_hint() else Time.get_ticks_msec() / 1000.0
	for i in 2:
		var wave := sin(t * 7.0 + i * 1.7) * 3.0
		var tip := knot + back * (r * (1.1 + i * 0.25)) + Vector2(0, r * (0.35 + i * 0.35) + wave)
		var mid := knot.lerp(tip, 0.5) + Vector2(0, -3.0 + wave * 0.5)
		StickStroke.polyline(self, StickStroke.bezier(knot, mid, tip, 6), w * 0.8, accent_color)
