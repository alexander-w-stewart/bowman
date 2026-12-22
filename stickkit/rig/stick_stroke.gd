@tool
class_name StickStroke
extends RefCounted
## Drawing helpers shared by every stick-style node (figures, bows, arrows, birds).
## Call these from a CanvasItem's _draw(). Everything is drawn as round-capped strokes,
## so all kit art shares one look.


## A straight stroke with round caps.
static func segment(ci: CanvasItem, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	ci.draw_line(a, b, color, width, true)
	ci.draw_circle(a, width * 0.5, color, true, -1.0, true)
	ci.draw_circle(b, width * 0.5, color, true, -1.0, true)


## A connected stroke through several points, with round joints and caps.
static func polyline(ci: CanvasItem, points: PackedVector2Array, width: float, color: Color) -> void:
	if points.size() < 2:
		return
	ci.draw_polyline(points, color, width, true)
	for p in points:
		ci.draw_circle(p, width * 0.5, color, true, -1.0, true)


## Points of a quadratic Bezier curve from p0 to p2 with control point p1.
static func bezier(p0: Vector2, p1: Vector2, p2: Vector2, steps: int = 12) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	return pts


## Collects every Bone2D under `root` (depth first, tree order) as
## [start, end, bone] triples in the local space of `space`.
## Bones shorter than `min_length` or named in `hidden` are skipped.
static func bone_segments(root: Node, space: CanvasItem, hidden: Array[StringName] = [], min_length: float = 2.0) -> Array:
	var out: Array = []
	_collect(root, space, hidden, min_length, out)
	return out


static func _collect(node: Node, space: CanvasItem, hidden: Array[StringName], min_length: float, out: Array) -> void:
	for child in node.get_children():
		if child is Bone2D:
			var bone := child as Bone2D
			if bone.get_length() >= min_length and not hidden.has(bone.name):
				var a := space.get_global_transform().affine_inverse() * bone.global_position
				var b := space.get_global_transform().affine_inverse() * (bone.global_transform * Vector2(bone.get_length(), 0))
				out.append([a, b, bone])
			_collect(bone, space, hidden, min_length, out)


## An arrow: `tip` is the point, `dir` points from tail to tip.
static func arrow(ci: CanvasItem, tip: Vector2, dir: Vector2, length: float, width: float,
		shaft_color: Color, head_color: Color, fletch_color: Color) -> void:
	dir = dir.normalized()
	var side := dir.orthogonal()
	var tail := tip - dir * length
	segment(ci, tail, tip - dir * 6.0, width, shaft_color)
	var head := PackedVector2Array([tip, tip - dir * 14.0 + side * 6.0, tip - dir * 10.0, tip - dir * 14.0 - side * 6.0])
	ci.draw_colored_polygon(head, head_color)
	for s in [-1.0, 1.0]:
		var f0 := tail + dir * 14.0
		ci.draw_line(f0, tail + side * 7.0 * s, fletch_color, width * 0.9, true)
		ci.draw_line(tail + dir * 7.0, tail + dir * -3.0 + side * 7.0 * s, fletch_color, width * 0.9, true)
