extends Node2D

## Animated one-shot effect: plays a pixel-effect SpriteFrames pack once, then
## frees itself. Used for enemy deaths, explosions and magic bursts.

const PACKS := {
	"fire_small": preload("res://assets/explosions/explosion-fire-32-a.tres"),
	"fire_medium": preload("res://assets/explosions/explosion-fire-48-a.tres"),
	"fire_large": preload("res://assets/explosions/explosion-fire-64-a.tres"),
	"fire_alt": preload("res://assets/explosions/explosion-fire-32-b.tres"),
	"frost": preload("res://assets/explosions/explosion-frost-48.tres"),
	"gold": preload("res://assets/explosions/explosion-gold-48.tres"),
	"toxic": preload("res://assets/explosions/explosion-toxic-48.tres"),
	"magic": preload("res://assets/magic/magic-fire-48.tres"),
	"magic_arcane": preload("res://assets/magic/magic-arcane-32.tres"),
	"hit_spark": preload("res://assets/hit-sparks/hit-spark-32-a.tres"),
	"hit_spark_fire": preload("res://assets/hit-sparks/hit-spark-fire-24.tres"),
	"smoke": preload("res://assets/smoke/smoke-gray-48.tres"),
	"dust": preload("res://assets/smoke/smoke-dust-48.tres"),
	"steam": preload("res://assets/smoke/steam-48.tres"),
	"flame": preload("res://assets/flames/flame-fire-48.tres"),
	# Big set pieces, from the unit effects sheets.
	"obliterate": preload("res://spriteframes/fx/fx_f4_obliterate.tres"),
	"manavortex": preload("res://spriteframes/fx/fx_f2_manavortex.tres"),
	"blood": preload("res://spriteframes/fx/fx_blood_explosion.tres"),
	"voidpulse": preload("res://spriteframes/fx/fx_f4_voidpulse.tres"),
	"shadownova": preload("res://spriteframes/fx/fx_f4_shadownova.tres"),
	"disintegrate": preload("res://spriteframes/fx/fx_disintegrate.tres"),
	"whiteexplosion": preload("res://spriteframes/fx/fx_whiteexplosion.tres"),
	"blast": preload("res://spriteframes/fx/fx_f3_blast.tres"),
	"boneswarm": preload("res://spriteframes/fx/fx_f3_boneswarm.tres"),
	"vortexswirl": preload("res://spriteframes/fx/fx_vortexswirl.tres"),
	"swirl": preload("res://spriteframes/fx/fx_swirl.tres"),
	"shadowcreep": preload("res://spriteframes/fx/fx_shadowcreep.tres"),
	"bloodground": preload("res://spriteframes/fx/fx_bloodground.tres"),
	"ringswirl": preload("res://spriteframes/fx/fx_ringswirl.tres"),
	"impact": preload("res://spriteframes/fx/fx_impact.tres"),
}

var _sprite: AnimatedSprite2D
var _pack: String = "fire_medium"
var _scale: float = 1.0
var _tint: Color = Color.WHITE


func setup(pack: String = "fire_medium", effect_scale: float = 1.0, tint: Color = Color.WHITE) -> void:
	_pack = pack
	_scale = maxf(effect_scale, 0.05)
	_tint = tint


func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = PACKS.get(_pack, PACKS["fire_medium"])
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.modulate = _tint
	_sprite.rotation = randf() * TAU
	_sprite.scale = Vector2.ONE * _scale
	add_child(_sprite)

	_sprite.play()
	_sprite.animation_finished.connect(queue_free)

	var frames := _sprite.sprite_frames
	var names := frames.get_animation_names()
	var count := frames.get_frame_count(names[0])
	var fps := frames.get_animation_speed(names[0])
	var lifetime := (float(count) / maxf(fps, 1.0)) + 0.2
	get_tree().create_timer(lifetime).timeout.connect(queue_free)

	var tween := create_tween()
	tween.tween_interval(lifetime * 0.6)
	tween.tween_property(_sprite, "modulate:a", 0.0, lifetime * 0.4)
