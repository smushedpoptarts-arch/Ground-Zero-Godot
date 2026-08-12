extends Node2D

var _life := 0.05
var _elapsed := 0.0


func _ready() -> void:
	get_tree().create_timer(_life).timeout.connect(queue_free)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / _life, 0.0, 1.0)
	var alpha := 1.0 - t
	var flash_color := Color(1.0, 0.95, 0.55, alpha)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(0, -6),
			Vector2(18, 0),
			Vector2(0, 6),
			Vector2(-4, 0),
		]),
		flash_color
	)
	draw_circle(Vector2(4, 0), 5.0, Color(1.0, 1.0, 0.8, alpha * 0.7))
