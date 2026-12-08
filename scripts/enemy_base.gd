extends CharacterBody2D

const EnemyHelpers = preload("res://scripts/enemy_helpers.gd")
const EnemyAI = preload("res://scripts/enemy_ai.gd")
const XPOrbFactory = preload("res://scripts/xp_orb_factory.gd")
## Private (underscore) so subclasses that declare their own SheetAnim cannot
## collide with it: a public const here is inherited and clashes on every
## child that preloads the same script.
const _SheetAnim = preload("res://scripts/sheet_anim.gd")
const PackAnim = preload("res://scripts/pack_anim.gd")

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
## Only a real death counts toward kill objectives. An enemy that despawns
## (a hunter culled far from the player) must NOT be credited as a kill.
var _died_for_real: bool = false
## Set by the grave spawner before the enemy enters the tree, so a roster
## creature can be drawn from its own sheet instead of the type's default.
## Empty = keep whatever the subclass draws.
var override_sheet: String = ""
## Tint laid over that sheet, so two creatures on similar art read apart.
var override_tint: Color = Color.WHITE
## Last direction this creature turned to, kept so the left/right animation can
## be chosen when it is standing still.
var _facing_dir: Vector2 = Vector2.RIGHT


## Swap the hand-drawn frames for a real sprite sheet. Called by the enemy
## subclasses instead of the SpriteFactory create_*() call. Leaves the drawn
## frames in place if the sheet is missing, so nothing breaks.
func use_sheet(sheet_name: String, fps: float = 6.0) -> bool:
	if sheet_name == "":
		return false
	var frames := _SheetAnim.frames_from_sheet("res://spritesheets/units/%s.png" % sheet_name, fps)
	if frames == null:
		push_warning("%s: no frames for sheet %s" % [name, sheet_name])
		return false
	sprite.sprite_frames = frames
	sprite.play(&"idle")
	return true


## Draw this creature from a craftpix-style pack (one folder per animation).
## Returns false and leaves the existing art alone if the pack is missing.
func use_pack(pack: String, fps: float = 8.0) -> bool:
	var frames := PackAnim.frames_for_pack(pack, fps)
	if frames == null:
		return false
	sprite.sprite_frames = frames
	sprite.flip_h = false
	sprite.play(&"walk")
	return true


func _ready() -> void:
	add_to_group("enemies")
	_ai = EnemyAI.new()
	_spawn_origin = global_position
	# A roster creature overrides its type's art. Done here, after the sprite
	# exists and before anything reads its modulate, so the first frame is
	# already the right creature.
	if override_sheet != "":
		use_sheet(override_sheet)
		if override_tint != Color.WHITE:
			sprite.modulate = override_tint
	_base_modulate = sprite.modulate
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged)
	_setup_sprite()
	# The box has to be the creature, not a number typed in a scene file.
	# Every enemy here draws from its own art at its own size, so the circle
	# is measured off the frame that is actually on screen.
	# Deferred: a subclass may still adjust its sprite scale in its own _ready,
	# and the box must be measured against the final drawn size, not a
	# half-applied one.
	_fit_hit_box.call_deferred()


func _setup_sprite() -> void:
	pass


## Size the collision circle to the drawn creature.
##
## Frames arrive already trimmed and standing 128px tall (pack_anim.gd
## TARGET_H), and the enemy scene's own root scale is what puts them at their
## real on-screen size. The footprint is the frame's width at that size, so the
## circle takes the body's share of it — a top-down creature is hit across its
## body, not from head to foot.
## Half the drawn body width. Measured against the real art, every enemy's
## trimmed frame comes out 44-50px wide on screen, so one share of that width
## gives them all the same hitbox — which is right, because they are all the
## same size. A per-type number in the scene file cannot know that.
const BODY_RADIUS_SHARE := 0.50


func _fit_hit_box() -> void:
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or sprite == null or sprite.sprite_frames == null:
		return
	var tex := _first_sprite_texture()
	if tex == null:
		return
	# Frames arrive from pack_anim.gd already trimmed to their own ink, so the
	# texture's width IS the creature's body width, not a canvas with padding.
	# The scale that matters is the SPRITE's (the guardian shrinks itself to a
	# set height), multiplied by whatever the scene's root adds on top.
	var drawn_scale: float = absf(sprite.global_scale.x)
	if drawn_scale <= 0.0:
		drawn_scale = absf(global_scale.x)
	var world_w: float = float(tex.get_width()) * drawn_scale
	var radius: float = maxf(world_w * BODY_RADIUS_SHARE, 8.0)
	var circle := shape_node.shape as CircleShape2D
	if circle == null:
		circle = CircleShape2D.new()
		shape_node.shape = circle
	circle.radius = radius
	# One line per enemy type, so the numbers can be read back instead of
	# guessed at when a hit feels wrong.
	print("[hitbox] %s: body %.1fpx wide -> radius %.1f" % [
		name, world_w, radius
	])


## The first frame of whichever animation is currently loaded.
func _first_sprite_texture() -> Texture2D:
	var frames := sprite.sprite_frames
	for anim in frames.get_animation_names():
		if frames.get_frame_count(anim) > 0:
			return frames.get_frame_texture(anim, 0)
	return null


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
			_play_directional(&"idle" if desired_velocity.length_squared() < 1.0 else &"walk")
		EnemyAI.State.SEARCH:
			desired_velocity = _ai.get_search_velocity(self, move_speed * 0.9)
			_play_directional(&"walk")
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


## True when this creature's sheet draws a real left and a real right, so the
## animation should carry the direction and the sprite must never be flipped.
func has_directional_art() -> bool:
	var frames := sprite.sprite_frames
	if frames == null:
		return false
	for base in [&"idle", &"walk"]:
		if not (frames.has_animation(StringName("%s_left" % base))
				and frames.has_animation(StringName("%s_right" % base))):
			return false
	return true


## Play `action`, letting the sheet choose left or right. Use this instead of
## _set_animation for any creature whose sheet has directional art.
func _play_directional(action: StringName) -> void:
	if not has_directional_art():
		_set_animation(action)
		return
	var anim := EnemyHelpers.directional_anim(sprite, action, _facing_dir, &"idle")
	if sprite.animation != anim:
		sprite.play(anim)


func take_damage(amount: int) -> void:
	health.take_damage(amount)
	_apply_lifesteal()
	FXManager.spawn_damage_number(global_position + Vector2(0.0, -22.0), amount)
	FXManager.hit_stop()


## Lifesteal upgrade: every hit heals the player, with the gun that landed it.
## Reading the global `lifesteal` instead meant a card taken on one gun paid out
## on every gun, and a card taken on another paid out on none.
func _apply_lifesteal() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var stats := player.get_node_or_null("PlayerStats")
	if stats == null:
		return
	var weapon := player.get_node_or_null("PlayerWeapon")
	var gun: int = int(weapon.current_type) if weapon != null and "current_type" in weapon else -1
	var amount: int = stats.get_lifesteal(gun) if stats.has_method("get_lifesteal") else int(stats.lifesteal)
	if amount <= 0:
		return
	var hp := player.get_node_or_null("Health")
	if hp != null and hp.has_method("heal"):
		hp.heal(amount)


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
	if direction.length_squared() > 0.0001:
		_facing_dir = direction.normalized()
	# A sheet with its own left and right is never mirrored: the animation
	# carries the direction instead.
	if has_directional_art():
		sprite.flip_h = false
		return
	# A pack is drawn facing one way, so the sprite mirrors to face the other.
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"walk"):
		sprite.flip_h = direction.x < 0.0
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
	# Objectives count kills; the node name says which kind it was.
	_died_for_real = true
	var objectives := get_tree().get_first_node_in_group("objectives")
	if objectives != null:
		var hint := _type_hint()
		# A guardian is its own mission, not a body in the horde count.
		if hint == "guardian" or hint == "blackhole":
			if objectives.has_method("notify_guardian_killed"):
				objectives.notify_guardian_killed(hint == "blackhole")
		elif objectives.has_method("notify_enemy_killed"):
			objectives.notify_enemy_killed(hint)
	# Survival's KILLS counter is fed from the same place, so a body that dies
	# is counted exactly once, whether a bullet, a rocket or a flame killed it.
	var survival := get_tree().get_first_node_in_group("survival_mode")
	if survival != null and survival.has_method("notify_kill"):
		survival.notify_kill()
	died.emit()
	_on_death_fx()
	var scene := get_tree().current_scene
	if scene != null:
		XPOrbFactory.spawn_orb(scene, global_position, xp_drop)
	queue_free()


func _exit_tree() -> void:
	# A despawn is not a kill: hunters culled far from the player must never be
	# credited to a "kill N" objective, or the counter climbs with no shots fired.
	if _died_for_real:
		return
	var objectives := get_tree().get_first_node_in_group("objectives")
	if objectives != null and objectives.has_method("notify_enemy_killed"):
		objectives.notify_enemy_killed(_type_hint())


func _type_hint() -> String:
	var n := name.to_lower()
	if n.contains("brute"):
		return "brute"
	if n.contains("runner"):
		return "runner"
	if n.contains("ranged"):
		return "ranged"
	if n.contains("guardian"):
		return "guardian"
	if n.contains("blackhole"):
		return "blackhole"
	if n.contains("screamer"):
		return "screamer"
	if n.contains("spitter"):
		return "spitter"
	return "regular"


func _on_death_fx() -> void:
	# Bigger enemies get a bigger explosion.
	var size := clampf(global_scale.x / 1.75, 0.75, 1.6)
	FXManager.spawn_death_burst(global_position, size)
	FXManager.play_sound(&"enemy_death", -6.0)
