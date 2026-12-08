extends Node2D

## A single flame puff in the flamethrower stream. Plays the looping flame
## animation once, drifts forward while spreading, and frees itself.

const FLAME_FRAMES := preload("res://assets/flames/flame-fire-64.tres")
const SMOKE_FRAMES := preload("res://assets/smoke/smoke-gray-32.tres")

var _velocity: Vector2 = Vector2.RIGHT * 220.0
var _life: float = 0.32
var _elapsed: float = 0.0
var _grow: float = 1.0
var _spin: float = 0.0
var _sprite: AnimatedSprite2D
var _smoke: AnimatedSprite2D


func configure(direction: Vector2, speed: float, life: float, size: float) -> void:
	_velocity = direction.normalized() * speed
	_life = maxf(life, 0.05)
	_grow = maxf(size, 0.1)
	_spin = randf_range(-2.2, 2.2)


func _ready() -> void:
	_build_flame()
	_build_smoke()
	get_tree().create_timer(_life + 0.15).timeout.connect(queue_free)


func _build_flame() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FLAME_FRAMES
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.modulate = Color(1.0, 0.85, 0.6, 1.0)
	_sprite.rotation = randf() * TAU
	_sprite.scale = Vector2.ONE * 0.35 * _grow
	_sprite.play()
	add_child(_sprite)


## A faint smoke puff on top of the flame, offset back, so the stream has depth.
func _build_smoke() -> void:
	_smoke = AnimatedSprite2D.new()
	_smoke.sprite_frames = SMOKE_FRAMES
	_smoke.centered = true
	_smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_smoke.modulate = Color(0.25, 0.22, 0.2, 0.35)
	_smoke.rotation = randf() * TAU
	_smoke.scale = Vector2.ONE * 0.5 * _grow
	_smoke.play()
	_smoke.z_index = -1
	add_child(_smoke)


func _process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / _life, 0.0, 1.0)

	# Flame spreads outward as it travels, slowing down. Kept gentle so the
	# stream actually carries to the damage range; _sync_travel() in
	# flame_jet.gd is tuned against these two numbers.
	position += _velocity * delta * (1.0 - t * 0.18)
	_velocity *= 0.986

	if _sprite != null:
		_sprite.rotation += _spin * delta
		# Grow and fade over its life.
		var s := lerpf(0.35, 1.05, t) * _grow
		_sprite.scale = Vector2.ONE * s
		_sprite.modulate.a = 1.0 - t * t

	if _smoke != null:
		_smoke.rotation -= _spin * 0.5 * delta
		var ss := lerpf(0.5, 1.3, t) * _grow
		_smoke.scale = Vector2.ONE * ss
		_smoke.modulate.a = (1.0 - t) * 0.35
