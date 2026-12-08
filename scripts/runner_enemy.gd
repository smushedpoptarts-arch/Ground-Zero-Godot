extends "res://scripts/enemy_base.gd"

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var sprint_speed: float = 165.0
@export var sprint_duration: float = 1.4
@export var sprint_rest: float = 0.45
@export var contact_damage: int = 10
@export var contact_range: float = 28.0
@export var contact_cooldown: float = 0.65

var _sprint_timer: float = 0.0
var _rest_timer: float = 0.0
var _contact_timer: float = 0.0
var _sprinting: bool = false


func _ready() -> void:
	xp_drop = 10
	sight_range = 320.0
	proximity_aggro_range = 190.0
	roam_speed = 58.0
	move_speed = 62.0
	super._ready()


func _setup_sprite() -> void:
	# Drawn from the pack's own folders, one animation per folder. The frames
	# arrive already trimmed and standing 62px tall, so no scale maths here.
	if not use_pack("Skeleton_Warrior_1"):
		use_sheet("neutral_ghoulie")
	sprite.play(&"walk")


func _get_combat_velocity(delta: float, player: Node2D) -> Vector2:
	if player == null:
		_sprinting = false
		return Vector2.ZERO

	if _rest_timer > 0.0:
		_rest_timer -= delta
		_sprinting = false
		return _ai.get_chase_velocity(
			self,
			_ai.get_combat_target(player, _detects_player),
			move_speed * 0.75
		)

	if not _sprinting:
		_sprinting = true
		_sprint_timer = sprint_duration

	_sprint_timer -= delta
	if _sprint_timer <= 0.0:
		_sprinting = false
		_rest_timer = sprint_rest
		return Vector2.ZERO

	return _ai.get_chase_velocity(
		self,
		_ai.get_combat_target(player, _detects_player),
		sprint_speed
	)


func _update_combat(delta: float, player: Node2D) -> void:
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	if player == null:
		_set_animation(&"idle")
		return

	if _sprinting:
		_set_animation(&"walk")
	elif velocity.length_squared() > 100.0:
		_set_animation(&"walk")
	else:
		_set_animation(&"idle")

	if global_position.distance_to(player.global_position) <= contact_range and _contact_timer <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(get_scaled_damage(contact_damage))
			_contact_timer = contact_cooldown
			_set_animation(&"attack")


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(1.0, 0.75, 0.25))
