extends "res://scripts/enemy_base.gd"

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var contact_damage: int = 1
@export var contact_range: float = 32.0
@export var contact_cooldown: float = 0.8

var _contact_timer: float = 0.0


func _setup_sprite() -> void:
	sprite.sprite_frames = SpriteFactory.create_zombie_walker_frames()
	sprite.play(&"idle")


func _get_combat_velocity(_delta: float, player: Node2D) -> Vector2:
	if player == null:
		return Vector2.ZERO
	return _ai.get_chase_velocity(
		self,
		_ai.get_combat_target(player, _detects_player),
		move_speed
	)


func _update_combat(delta: float, player: Node2D) -> void:
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	if player == null:
		_set_animation(&"idle")
		return

	if velocity.length_squared() > 100.0:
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
	FXManager.spawn_hit_sparks(global_position, Color(1.0, 0.55, 0.45))
