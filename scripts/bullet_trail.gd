extends Node2D

## Short fading streak behind a bullet, so shots read as moving fast.

@export var trail_length: float = 22.0
@export var trail_width: float = 2.5
@export var life: float = 0.09

var _color: Color = Color(1.0, 0.9, 0.45, 0.85)
var _elapsed: float = 0.0


func setup(color: Color) -> void:
	_color = color


func _ready() -> void:
	z_index = -1
	get_tree().create_timer(life).timeout.connect(queue_free)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / life, 0.0, 1.0)
	var c := _color
	c.a = _color.a * (1.0 - t)
	# Draw backwards from the bullet so the streak trails behind it.
	draw_line(Vector2(-trail_length, 0.0), Vector2.ZERO, c, trail_width)
