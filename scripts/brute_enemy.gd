extends "res://scripts/enemy_base.gd"

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var charge_speed: float = 220.0
@export var charge_windup: float = 0.5
@export var charge_duration: float = 0.65
@export var charge_cooldown: float = 1.8
@export var contact_damage: int = 20
@export var contact_range: float = 36.0

enum ChargePhase { NONE, WINDUP, DASH }

var _charge_phase: ChargePhase = ChargePhase.NONE
var _phase_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _charge_dir: Vector2 = Vector2.RIGHT
var _contact_timer: float = 0.0


func _ready() -> void:
	xp_drop = 15
	sight_range = 260.0
	proximity_aggro_range = 150.0
	roam_speed = 32.0
	move_speed = 42.0
	super._ready()
	_cooldown_timer = charge_cooldown * 0.25


func _setup_sprite() -> void:
	# Drawn from the pack's own folders, one animation per folder. The frames
	# arrive already trimmed and standing 62px tall, so no scale maths here.
	# Zombie Villager 2 — the one zombie pack not already on the board.
	# The Minotaur is quarantined and out of the game.
	if not use_pack("Zombie_Villager_2"):
		use_sheet("neutral_ghoulie")
	sprite.play(&"walk")


func _get_combat_velocity(delta: float, player: Node2D) -> Vector2:
	if player == null:
		_reset_charge()
		return Vector2.ZERO

	var target := _ai.get_combat_target(player, _detects_player)
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)

	match _charge_phase:
		ChargePhase.NONE:
			var to_player := target - global_position
			if to_player.length_squared() <= 6400.0 and _cooldown_timer <= 0.0:
				_start_windup(player if _detects_player else null, target)
				return Vector2.ZERO
			return _ai.get_chase_velocity(self, target, move_speed)
		ChargePhase.WINDUP:
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_start_dash()
			return Vector2.ZERO
		ChargePhase.DASH:
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_reset_charge()
				_cooldown_timer = charge_cooldown
			return _charge_dir * charge_speed
	return Vector2.ZERO


func _update_combat(delta: float, player: Node2D) -> void:
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	if player == null:
		_set_animation(&"idle")
		return

	match _charge_phase:
		ChargePhase.WINDUP:
			_set_animation(&"attack")
		ChargePhase.DASH:
			_set_animation(&"walk")
		_:
			_set_animation(&"walk" if velocity.length_squared() > 50.0 else &"idle")

	if global_position.distance_to(player.global_position) <= contact_range and _contact_timer <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(get_scaled_damage(contact_damage))
			_contact_timer = 0.9
			_set_animation(&"attack")


func _start_windup(player: Node2D, target: Vector2) -> void:
	_charge_phase = ChargePhase.WINDUP
	_phase_timer = charge_windup
	if player != null:
		_charge_dir = global_position.direction_to(player.global_position)
	else:
		_charge_dir = global_position.direction_to(target)


func _start_dash() -> void:
	_charge_phase = ChargePhase.DASH
	_phase_timer = charge_duration


func _reset_charge() -> void:
	_charge_phase = ChargePhase.NONE
	_phase_timer = 0.0


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(0.55, 0.65, 0.95))
