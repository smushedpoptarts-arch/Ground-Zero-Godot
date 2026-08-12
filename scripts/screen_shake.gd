extends Camera2D

var _shake_strength: float = 0.0
var _shake_duration: float = 0.0


func shake(strength: float, duration: float = 0.15) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(_shake_duration, duration)


func _process(delta: float) -> void:
	if _shake_duration <= 0.0:
		offset = Vector2.ZERO
		return

	_shake_duration -= delta
	offset = Vector2(
		randf_range(-1.0, 1.0),
		randf_range(-1.0, 1.0)
	) * _shake_strength
	_shake_strength = lerpf(_shake_strength, 0.0, delta * 10.0)

	if _shake_duration <= 0.0:
		offset = Vector2.ZERO
		_shake_strength = 0.0
