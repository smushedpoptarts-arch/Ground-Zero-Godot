extends "res://scripts/hunter_enemy.gd"

## SCREAMER — fast off-screen hunter that shrieks.
##
## It closes the gap quickly, and every few seconds it lets out a shriek that
## wakes nearby enemies and drags them onto the player. It's the one that makes
## standing still dangerous, because it doesn't just come for you, it brings the
## neighbourhood with it.

@export var sprint_speed: float = 190.0
@export var contact_damage: int = 12
@export var contact_range: float = 30.0
@export var contact_cooldown: float = 0.7
@export var shriek_interval: float = 7.0
@export var shriek_radius: float = 420.0
@export var shriek_cooldown_after_spawn: float = 2.5

var _contact_timer: float = 0.0
var _shriek_timer: float = 0.0


func _ready() -> void:
	xp_drop = 12
	move_speed = 95.0
	roam_speed = 60.0
	sheet_tint = Color(1.0, 0.92, 0.92)
	super._ready()
	_shriek_timer = shriek_cooldown_after_spawn


func _get_combat_velocity(_delta: float, player: Node2D) -> Vector2:
	if player == null:
		return Vector2.ZERO
	# Sprint while it still has a reason to be hunting, then fall back to a
	# walk once it has lost you.
	var speed := sprint_speed if is_hunting() else move_speed
	return _ai.get_chase_velocity(
		self,
		_ai.get_combat_target(player, _detects_player),
		speed
	)


func _update_combat(delta: float, player: Node2D) -> void:
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	_tick_shriek(delta)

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


func _tick_shriek(delta: float) -> void:
	_shriek_timer = maxf(_shriek_timer - delta, 0.0)
	if _shriek_timer > 0.0:
		return
	_shriek_timer = shriek_interval
	_shriek()


## Wake every enemy nearby and point it at the player.
func _shriek() -> void:
	var player := EnemyHelpers.get_player(get_tree())
	if player == null:
		return

	FXManager.spawn_burst(global_position, "magic_arcane", 1.1)
	FXManager.play_sound(&"enemy_death", -10.0, 1.45)

	var pulled := 0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node == self:
			continue
		if global_position.distance_to(node.global_position) > shriek_radius:
			continue
		if node.has_method("alert_to_defend"):
			node.alert_to_defend(player.global_position)
			pulled += 1

	if pulled > 0:
		FXManager.screen_shake(1.6, 0.1)


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(1.0, 0.55, 0.55))

func _setup_sprite() -> void:
	# Drawn from the pack's own folders, one animation per folder.
	if not use_pack("Zombie_Villager_3"):
		use_sheet("neutral_ghoulie")
	sprite.play(&"walk")
