extends ColorRect

## Brief red edge flash when the player takes damage.


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0.85, 0.1, 0.08, 0.38)
	modulate.a = 0.0
	set_anchors_preset(Control.PRESET_FULL_RECT)


func flash() -> void:
	modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
