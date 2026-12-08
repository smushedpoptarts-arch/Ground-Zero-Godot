extends "res://scripts/hunter_enemy.gd"

## SPITTER — ranged off-screen hunter.
##
## It keeps its distance and lobs acid. Where the Screamer rushes you, the
## Spitter makes you move: standing still in the open gets you melted. It backs
## off when you close in, so it stays a problem instead of a free kill.

const EnemyBulletScene = preload("res://scenes/enemy_bullet.tscn")

@export var preferred_range: float = 260.0
@export var too_close_range: float = 150.0
@export var spit_damage: int = 9
@export var spit_speed: float = 260.0
@export var spit_interval: float = 2.2
@export var spit_cooldown_after_spawn: float = 1.6

var _spit_timer: float = 0.0


func _ready() -> void:
	xp_drop = 14
	move_speed = 78.0
	roam_speed = 45.0
	sheet_tint = Color(0.88, 1.0, 0.92)
	super._ready()
	_spit_timer = spit_cooldown_after_spawn


func _get_combat_velocity(_delta: float, player: Node2D) -> Vector2:
	if player == null:
		return Vector2.ZERO

	var dist := global_position.distance_to(player.global_position)
	# Too close: back away. Too far: close in. Otherwise strafe and shoot.
	if dist < too_close_range:
		return global_position.direction_to(player.global_position) * -move_speed
	if dist > preferred_range:
		return _ai.get_chase_velocity(
			self,
			_ai.get_combat_target(player, _detects_player),
			move_speed
		)

	var to_player := global_position.direction_to(player.global_position)
	var strafe := to_player.rotated(PI * 0.5)
	if int(Time.get_ticks_msec() / 1200) % 2 == 0:
		strafe = -strafe
	return strafe * move_speed * 0.6


func _update_combat(delta: float, player: Node2D) -> void:
	_spit_timer = maxf(_spit_timer - delta, 0.0)
	if player == null:
		_set_animation(&"idle")
		return

	if _spit_timer <= 0.0 and _detects_player:
		_spit_at(player)

	if velocity.length_squared() > 60.0:
		_set_animation(&"walk")
	else:
		_set_animation(&"idle")


func _spit_at(player: Node2D) -> void:
	_spit_timer = spit_interval
	_set_animation(&"attack")

	var bullet := EnemyBulletScene.instantiate()
	bullet.speed = spit_speed
	bullet.damage = get_scaled_damage(spit_damage)
	var heading := global_position.direction_to(player.global_position)
	bullet.direction = heading
	var parent := get_tree().current_scene.get_node_or_null("Bullets")
	if parent == null:
		parent = get_tree().current_scene
	parent.add_child(bullet)
	bullet.global_position = global_position + heading * 16.0
	bullet.global_rotation = heading.angle()

	FXManager.play_sound(&"gunshot", -12.0, 0.7)


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(0.6, 1.0, 0.5))

func _setup_sprite() -> void:
	# Drawn from the pack's own folders, one animation per folder.
	if not use_pack("Skeleton_Crusader_3"):
		use_sheet("neutral_ghoulie")
	sprite.play(&"walk")
