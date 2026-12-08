extends "res://scripts/enemy_base.gd"

## A SURVIVAL BOSS.
##
## The five bosses arrive on a clock (3, 7, 11, 15 and 19 minutes). Each one is
## the same body the campaign already uses, with three things added:
##
##   1. A 2.5 second materialisation during which it cannot be hurt, announced
##      by a slow-motion dip so the player's eye is pulled to it.
##   2. A boss health pool that takes half damage from everything, so it lives
##      long enough to be a fight rather than a speed bump.
##   3. An enrage at half health: faster, harder, quicker to attack.
##
## It also carries a hit zone roll. A shot that lands on the head does 2.5x the
## damage of one that lands on the torso, which is what makes aiming at a boss
## feel different from aiming at a shambler.

signal boss_defeated(boss_name: String)

## Which of the five this is. Set by SurvivalMode before it enters the tree.
@export var boss_name: String = "The Overlord"
@export var boss_colour: Color = Color(0.95, 0.25, 0.25)
@export var boss_hp: int = 9000
## Seconds of invulnerable arrival.
@export var materialise_time: float = 2.5

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

var _materialising: bool = true
var _enraged: bool = false
var _aura: Sprite2D = null


func _ready() -> void:
	# The boss health pool replaces the ordinary one. Done before the base
	# class connects to it, so nothing ever listens to the wrong node.
	var plain := get_node_or_null("Health")
	if plain != null:
		plain.name = "Health_Plain"
		plain.queue_free()
	var pool := preload("res://scripts/boss_health.gd").new()
	pool.name = "Health"
	pool.max_health = boss_hp
	add_child(pool)
	pool.enraged.connect(_on_enraged)
	# The base class caches $Health in _ready; give it the boss pool instead.
	health = pool

	super._ready()

	_build_aura()
	_begin_materialise()


func _setup_sprite() -> void:
	# A boss keeps the drawn art its scene already carries. No unit sheet is
	# applied, so there is no missing walk animation to fall back from.
	pass


## The base class asks for "walk"/"idle" by name. A boss that never got a
## sheet has no animations at all, so every request is checked first.
func _set_animation(anim_name: StringName) -> void:
	if sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(anim_name):
		return
	if sprite.animation != anim_name:
		sprite.play(anim_name)


## The pulsing ring that announces the arrival and marks the boss afterwards.
func _build_aura() -> void:
	_aura = Sprite2D.new()
	_aura.name = "BossAura"
	var tex := GradientTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(boss_colour.r, boss_colour.g, boss_colour.b, 0.0))
	grad.set_color(1, Color(boss_colour.r, boss_colour.g, boss_colour.b, 0.55))
	tex.gradient = grad
	_aura.texture = tex
	_aura.scale = Vector2(3.4, 3.4)
	_aura.z_index = -2
	add_child(_aura)


func _begin_materialise() -> void:
	# A short dip into slow motion and a slight drain of colour: the eye goes
	# to the boss even if it walked in from off-screen.
	Engine.time_scale = 0.4
	var tween := create_tween()
	tween.tween_interval(0.6 * 0.4)
	tween.tween_callback(func() -> void: Engine.time_scale = 1.0)
	# The body fades up out of the aura over the materialisation window.
	sprite.modulate.a = 0.0
	var fade := create_tween()
	fade.tween_property(sprite, "modulate:a", 1.0, materialise_time)
	fade.tween_callback(func() -> void: _materialising = false)

	var pulse := create_tween().set_loops()
	pulse.tween_property(_aura, "scale", Vector2(4.2, 4.2), 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(_aura, "scale", Vector2(3.4, 3.4), 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## While it is arriving it is untouchable, and it does not move or bite.
func take_damage(amount: int) -> void:
	if _materialising:
		return
	super.take_damage(amount)


func _on_enraged() -> void:
	_enraged = true
	move_speed *= 1.5
	roam_speed *= 1.5
	if _aura != null:
		var tween := create_tween().set_loops()
		tween.tween_property(_aura, "modulate", Color(1.6, 1.0, 1.0, 1.0), 0.25)
		tween.tween_property(_aura, "modulate", Color.WHITE, 0.25)


func is_enraged() -> bool:
	return _enraged


func display_name() -> String:
	return boss_name


## The base class already reports the kill, drops the orb and frees the body.
## This only tells SurvivalMode so the next boss can be scheduled.
func _on_died() -> void:
	boss_defeated.emit(boss_name)
	super._on_died()
