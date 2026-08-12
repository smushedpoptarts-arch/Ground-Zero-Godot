extends Node2D

var _color := Color(1.0, 0.85, 0.35)
var _particles: Array[Dictionary] = []
var _life := 0.22
var _elapsed := 0.0


func setup(color: Color = Color(1.0, 0.85, 0.35)) -> void:
	_color = color
	for i in 6:
		_particles.append({
			"dir": Vector2.from_angle(randf() * TAU),
			"speed": randf_range(90.0, 220.0),
			"size": randf_range(2.0, 5.0),
			"offset": Vector2.ZERO,
		})


func _ready() -> void:
	if _particles.is_empty():
		setup()
	get_tree().create_timer(_life).timeout.connect(queue_free)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	for p in _particles:
		p["offset"] += p["dir"] * p["speed"] * delta
		p["speed"] *= 0.92


func _draw() -> void:
	var alpha := clampf(1.0 - (_elapsed / _life), 0.0, 1.0)
	for p in _particles:
		var c := _color
		c.a = alpha * 0.9
		draw_circle(p["offset"], p["size"], c)
