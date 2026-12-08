extends Camera2D

## Camera shake with a decaying trauma value. Trauma is raised by impacts and
## falls off over time, so a burst of hits feels punchy and settles smoothly
## instead of snapping back. Uses smooth noise so it's a rumble, not a jitter.

@export var max_offset: Vector2 = Vector2(14.0, 14.0)
@export var max_roll: float = 0.035
@export var trauma_decay: float = 1.6
@export var noise_speed: float = 28.0

var _trauma: float = 0.0
var _time: float = 0.0


func shake(strength: float, duration: float = 0.15) -> void:
	# `strength` from callers is roughly 1..6; map it onto trauma 0..1.
	var add := clampf(strength / 6.0, 0.05, 1.0)
	# Longer durations mean more sustained shake, so add a little more trauma.
	add *= clampf(duration / 0.12, 0.6, 1.4)
	_trauma = clampf(_trauma + add, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta * noise_speed

	if _trauma <= 0.0:
		offset = Vector2.ZERO
		rotation = 0.0
		return

	# Squared trauma makes small hits subtle and big hits dramatic.
	var amount := _trauma * _trauma

	offset = Vector2(
		max_offset.x * amount * _noise(_time, 0.0),
		max_offset.y * amount * _noise(_time, 100.0)
	)
	rotation = max_roll * amount * _noise(_time, 200.0)

	_trauma = maxf(_trauma - trauma_decay * delta, 0.0)


## Cheap smooth 1D noise in the range -1..1.
func _noise(t: float, seed_offset: float) -> float:
	var a := sin((t + seed_offset) * 0.9)
	var b := sin((t + seed_offset) * 2.3 + 1.7)
	var c := sin((t + seed_offset) * 4.1 + 3.9)
	return (a * 0.5 + b * 0.3 + c * 0.2)
