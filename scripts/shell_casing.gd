extends Node2D

## A spent shell casing. Pops out of the gun sideways, arcs, hits the ground,
## then fades out.

@export var life: float = 1.1

var _velocity: Vector2 = Vector2.ZERO
var _spin: float = 0.0
var _elapsed: float = 0.0
var _grounded: bool = false
var _color: Color = Color(0.85, 0.68, 0.28)


func configure(direction: Vector2, speed: float) -> void:
	_velocity = direction * speed
	_spin = randf_range(-14.0, 14.0)


func _ready() -> void:
	z_index = 3
	get_tree().create_timer(life).timeout.connect(_fade_and_free)


func _process(delta: float) -> void:
	_elapsed += delta

	if not _grounded:
		_velocity *= 0.90
		position += _velocity * delta
		rotation += _spin * delta
		# Touch down after a short hop.
		if _elapsed > 0.18:
			_grounded = true
			rotation = randf_range(0.0, TAU)
	else:
		_velocity = Vector2.ZERO

	queue_redraw()


func _fade_and_free() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


func _draw() -> void:
	# Small brass rectangle, 4x2 px.
	draw_rect(Rect2(-2.0, -1.0, 4.0, 2.0), _color)
	draw_rect(Rect2(-2.0, -1.0, 4.0, 1.0), _color.lightened(0.35))
