extends CharacterBody2D

const EnemyHelpers = preload("res://scripts/enemy_helpers.gd")
const EnemyAI = preload("res://scripts/enemy_ai.gd")
const XPOrbFactory = preload("res://scripts/xp_orb_factory.gd")

signal died

@export var xp_drop: int = 8
@export var sight_range: float = 280.0
@export var sight_fov_deg: float = 280.0
@export var proximity_aggro_range: float = 160.0
@export var lose_sight_time: float = 3.5
@export var roam_speed: float = 42.0
@export var roam_radius: float = 110.0
@export var move_speed: float = 90.0

@onready var health: Node = $Health
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _ai: EnemyAI
var _spawn_origin: Vector2
var _home_spawner: Node2D = null
var _guard_radius: float = 170.0
var _max_chase_from_spawner: float = 240.0
var _base_modulate: Color
var _sees_player: bool = false
var _detects_player: bool = false
var _damage_mult: float = 1.0


func _ready() -> void:
	add_to_group("enemies")
	_ai = EnemyAI.new()
	_spawn_origin = global_position
	_base_modulate = sprite.modulate
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	_setup_sprite()


func _setup_sprite() -> void:
	pass


func _physics_process(delta: float) -> void:
	if not health.is_alive():
		return

	var player := EnemyHelpers.get_player(get_tree())
	_update_home_origin()
	_check_spawner_threat(player)

	var space := get_world_2d().direct_space_state
	var awareness := _ai.update(
		self,
		player,
		space,
		delta,
		sight_range,
		sight_fov_deg,
		lose_sight_time,
		roam_speed,
		roam_radius,
		_spawn_origin,
		proximity_aggro_range
	)
	_detects_player = awareness.get("detected", false)
	_sees_player = awareness.get("sees", false)

	var desired_velocity := Vector2.ZERO
	match _ai.state:
		EnemyAI.State.ROAM:
			desired_velocity = _ai.get_roam_velocity(self, roam_speed)
			_set_animation(&"idle" if desired_velocity.length_squared() < 1.0 else &"walk")
		EnemyAI.State.SEARCH:
			desired_velocity = _ai.get_search_velocity(self, move_speed * 0.9)
			_set_animation(&"walk")
		EnemyAI.State.COMBAT:
			desired_velocity = _get_combat_velocity(delta, player)
			if desired_velocity.length_squared() < 1.0:
				desired_velocity = _ai.get_chase_velocity(
					self,
					_ai.get_combat_target(player, _detects_player),
					move_speed * 0.85
				)
			_update_combat(delta, player)

	_update_facing(desired_velocity, player)
	desired_velocity = _clamp_guard_velocity(desired_velocity)
	velocity = EnemyHelpers.apply_separation(self, desired_velocity, delta)
	move_and_slide()


func assign_home_spawner(spawner: Node2D) -> void:
	_home_spawner = spawner
	_spawn_origin = spawner.global_position
	if spawner.has_method("get_guard_radius"):
		_guard_radius = spawner.get_guard_radius()


func alert_to_defend(player_pos: Vector2) -> void:
	_ai.enter_combat(self, player_pos)


func _update_home_origin() -> void:
	if _home_spawner != null and is_instance_valid(_home_spawner):
		_spawn_origin = _home_spawner.global_position


func _check_spawner_threat(player: Node2D) -> void:
	if player == null or _home_spawner == null or not is_instance_valid(_home_spawner):
		return
	if _home_spawner.has_method("is_operational") and not _home_spawner.is_operational():
		return
	if player.global_position.distance_to(_home_spawner.global_position) <= _guard_radius:
		_ai.enter_combat(self, player.global_position)


func _clamp_guard_velocity(vel: Vector2) -> Vector2:
	if vel.length_squared() <= 0.0:
		return vel
	if _home_spawner == null or not is_instance_valid(_home_spawner):
		return vel
	if _ai.state != EnemyAI.State.COMBAT:
		return vel

	var player := EnemyHelpers.get_player(get_tree())
	if player != null and global_position.distance_to(player.global_position) <= 300.0:
		return vel

	var spawner_pos := _home_spawner.global_position
	var dist := global_position.distance_to(spawner_pos)
	if dist <= _max_chase_from_spawner:
		return vel

	return global_position.direction_to(spawner_pos) * vel.length()


func _get_combat_velocity(_delta: float, _player: Node2D) -> Vector2:
	return Vector2.ZERO


func _update_combat(_delta: float, _player: Node2D) -> void:
	pass


func _update_facing(desired_velocity: Vector2, player: Node2D) -> void:
	if desired_velocity.length_squared() > 1.0:
		face_direction(desired_velocity.normalized())
	elif _ai.state == EnemyAI.State.COMBAT and player != null and _sees_player:
		face_direction((player.global_position - global_position).normalized())
	elif _ai.facing.length_squared() > 0.01:
		face_direction(_ai.facing)


func take_damage(amount: int) -> void:
	health.take_damage(amount)


func apply_difficulty(level: int) -> void:
	var speed_mult := DifficultyManager.speed_multiplier()
	var health_mult := DifficultyManager.health_multiplier()
	_damage_mult = DifficultyManager.damage_multiplier()

	health.max_health = maxi(int(round(health.max_health * health_mult)), 1)
	health.current_health = health.max_health
	move_speed *= speed_mult
	roam_speed *= speed_mult
	sight_range *= DifficultyManager.sight_range_multiplier()
	_apply_type_difficulty(level)


func _apply_type_difficulty(_level: int) -> void:
	pass


func get_scaled_damage(base: int) -> int:
	return maxi(int(round(base * _damage_mult)), 1)


func face_direction(direction: Vector2) -> void:
	EnemyHelpers.face_direction_topdown(sprite, direction)


func _set_animation(anim_name: StringName) -> void:
	if sprite.animation != anim_name:
		sprite.play(anim_name)


func _on_damaged(_amount: int, _remaining: int) -> void:
	EnemyHelpers.flash_sprite(sprite, _base_modulate, get_tree())
	_on_hit_alert()


func _on_hit_alert() -> void:
	var player := EnemyHelpers.get_player(get_tree())
	if player == null:
		return

	_ai.enter_combat(self, player.global_position)

	var space := get_world_2d().direct_space_state
	if not EnemyAI.has_line_of_sight(global_position, player.global_position, space):
		var offset := player.global_position - global_position
		if offset.length() <= sight_range * 1.2:
			_ai.last_known_player_pos = player.global_position


func _on_died() -> void:
	died.emit()
	_on_death_fx()
	var scene := get_tree().current_scene
	if scene != null:
		XPOrbFactory.spawn_orb(scene, global_position, xp_drop)
	queue_free()


func _on_death_fx() -> void:
	FXManager.spawn_death_burst(global_position)
	FXManager.play_sound(&"enemy_death", -6.0)
