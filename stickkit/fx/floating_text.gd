class_name FloatingText
extends Node2D
## Text that pops up, rises and fades (damage numbers, points).

@export var rise := 90.0
@export var duration := 0.9


static func spawn(parent: Node, at: Vector2, text: String, color: Color = Color.WHITE, size: int = 40) -> FloatingText:
	var ft := FloatingText.new()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(300, size * 1.4)
	label.position = -label.size * 0.5
	ft.add_child(label)
	parent.add_child(ft)
	ft.global_position = at
	return ft


func _ready() -> void:
	z_index = 50
	scale = Vector2(0.4, 0.4)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", position.y - rise, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(self, "modulate:a", 0.0, duration * 0.4).set_delay(duration * 0.6)
	tw.chain().tween_callback(queue_free)
