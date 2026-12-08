extends Node2D

## Animated hit spark driven by the pixel-effect SpriteFrames packs.
## Plays once, then frees itself. Colour, size and rotation vary per hit so
## rapid fire doesn't look like the same stamp repeated.

const SPARK_SMALL := preload("res://assets/hit-sparks/hit-spark-16.tres")
const SPARK_MEDIUM := preload("res://assets/hit-sparks/hit-spark-32-a.tres")
const SPARK_LARGE := preload("res://assets/hit-sparks/hit-spark-48.tres")

const SPARK_FIRE := preload("res://assets/hit-sparks/hit-spark-fire-24.tres")
const SPARK_FROST := preload("res://assets/hit-sparks/hit-spark-frost-32.tres")
const SPARK_ARCANE := preload("res://assets/hit-sparks/hit-spark-arcane-32.tres")
const SPARK_WHITE := preload("res://assets/hit-sparks/hit-spark-white-32.tres")

@export var base_scale: float = 1.0

var _color: Color = Color(1.0, 0.85, 0.35)
var _tier: int = 1
var _sprite: AnimatedSprite2D


func setup(color: Color = Color(1.0, 0.85, 0.35), tier: int = 1) -> void:
	_color = color
	_tier = maxi(tier, 1)


func _ready() -> void:
	_build_sprite()
	_animate()


func _build_sprite() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _pick_frames()
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.modulate = _color

	# Random rotation and slight scale jitter so repeats don't look identical.
	_sprite.rotation = randf() * TAU
	var tier_grow := 1.0 + float(_tier - 1) * 0.18
	var jitter := randf_range(0.88, 1.12)
	_sprite.scale = Vector2.ONE * base_scale * tier_grow * jitter

	add_child(_sprite)


## Choose an effect sheet from the tint. Warm tints get fire, cool tints get
## frost, purple gets arcane, everything else the neutral white spark.
func _pick_frames() -> SpriteFrames:
	var h := _color.h
	var s := _color.s
	if s < 0.18:
		return SPARK_WHITE
	if h >= 0.02 and h < 0.13:
		return SPARK_FIRE
	if h >= 0.45 and h < 0.75:
		return SPARK_FROST
	if h >= 0.70 and h < 0.95:
		return SPARK_ARCANE
	return SPARK_MEDIUM


func _animate() -> void:
	if _sprite.sprite_frames == null:
		queue_free()
		return

	_sprite.play()
	_sprite.animation_finished.connect(queue_free)

	# Safety net so a stuck animation never leaks the node.
	var frames := _sprite.sprite_frames
	var names := frames.get_animation_names()
	var count := frames.get_frame_count(names[0])
	var fps := frames.get_animation_speed(names[0])
	var lifetime := (float(count) / maxf(fps, 1.0)) + 0.2
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

	var tween := create_tween()
	tween.tween_interval(lifetime * 0.6)
	tween.tween_property(_sprite, "modulate:a", 0.0, lifetime * 0.4)
