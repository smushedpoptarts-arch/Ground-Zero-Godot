extends Label

## Floating damage number: rises and fades, then frees itself.

var _rise: float = 34.0
var _life: float = 0.55
var _elapsed: float = 0.0
var _drift: float = 0.0


func setup(amount: int, color: Color = Color(1.0, 0.95, 0.75), big: bool = false) -> void:
	text = str(amount)
	modulate = color
	z_index = 80
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drift = randf_range(-14.0, 14.0)
	if big:
		_life = 0.75
		_rise = 46.0

	var settings := LabelSettings.new()
	settings.font_size = 18 if big else 13
	settings.outline_size = 4
	settings.outline_color = Color(0.0, 0.0, 0.0, 0.9)
	settings.font_color = color
	label_settings = settings

	# Nudge each number so a burst of hits doesn't stack into one blob.
	position += Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 6.0))


func _process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / _life, 0.0, 1.0)

	position += Vector2(_drift, -_rise) * delta * (1.0 - t * 0.6)
	modulate.a = 1.0 - t * t

	if t >= 1.0:
		queue_free()
