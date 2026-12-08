extends "res://scripts/enemy_base.gd"

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var bullet_scene: PackedScene
@export var fire_rate: float = 1.45
@export var shoot_range: float = 320.0
@export var keep_distance: float = 160.0

var _fire_cooldown: float = 0.0
var _base_fire_rate: float = 0.0
var _strafe_dir: float = 1.0
var _strafe_timer: float = 0.0


func _ready() -> void:
	xp_drop = 12
	_base_fire_rate = fire_rate
	super._ready()


func _apply_type_difficulty(_level: int) -> void:
	fire_rate = _base_fire_rate * DifficultyManager.spawn_interval_multiplier()


func _setup_sprite() -> void:
	# Drawn from the pack's own folders, one animation per folder. The frames
	# arrive already trimmed and standing 62px tall, so no scale maths here.
	if not use_pack("Skeleton_Crusader_1"):
		use_sheet("neutral_ghoulie")
	sprite.play(&"walk")


func _get_combat_velocity(_delta: float, player: Node2D) -> Vector2:
	if player == null:
		return Vector2.ZERO

	var target := _ai.get_combat_target(player, _detects_player)
	var offset := target - global_position
	var distance := offset.length()
	if distance <= 0.0:
		return Vector2.ZERO

	var direction := offset / distance
	if distance > keep_distance:
		return direction * move_speed

	if distance < keep_distance * 0.75:
		return -direction * move_speed * 0.9

	_strafe_timer -= _delta
	if _strafe_timer <= 0.0:
		_strafe_dir = -1.0 if randf() > 0.5 else 1.0
		_strafe_timer = randf_range(0.6, 1.4)
	return direction.rotated(PI * 0.5 * _strafe_dir) * move_speed * 0.65


func _update_combat(delta: float, player: Node2D) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	if player == null:
		_set_animation(&"idle")
		return

	var distance := global_position.distance_to(player.global_position)
	var has_shot := _sees_player and distance <= shoot_range

	if has_shot and _fire_cooldown <= 0.0:
		_set_animation(&"attack")
		var direction := global_position.direction_to(player.global_position)
		_shoot(direction)
		_fire_cooldown = fire_rate
	elif velocity.length_squared() > 100.0:
		_set_animation(&"walk")
	else:
		_set_animation(&"idle")


func _shoot(direction: Vector2) -> void:
	if bullet_scene == null:
		return

	var bullet := bullet_scene.instantiate() as Node2D
	bullet.global_position = global_position + direction * 18.0
	bullet.global_rotation = direction.angle()
	if bullet.has_method("set_damage"):
		bullet.set_damage(get_scaled_damage(10))

	var bullets := get_tree().current_scene.get_node_or_null("EnemyBullets")
	if bullets:
		bullets.add_child(bullet)
	else:
		get_tree().current_scene.add_child(bullet)


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(0.85, 0.45, 1.0))


func _on_death_fx() -> void:
	super._on_death_fx()
	FXManager.play_sound(&"enemy_death", -6.0, 0.9)
