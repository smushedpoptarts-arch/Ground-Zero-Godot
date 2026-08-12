extends RefCounted

## Roam near home until the player is detected, then chase and attack.
## Detection uses proximity + line-of-sight. FOV only limits aiming/shooting.

enum State { ROAM, SEARCH, COMBAT }

const ENVIRONMENT_MASK := 16

var state: State = State.ROAM
var last_known_player_pos: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.RIGHT

var _roam_target: Vector2 = Vector2.ZERO
var _roam_pause: float = 0.0
var _search_timer: float = 0.0
var _combat_lost_sight: float = 0.0


func update(
	enemy: CharacterBody2D,
	player: Node2D,
	space: PhysicsDirectSpaceState2D,
	delta: float,
	sight_range: float,
	sight_fov_deg: float,
	lose_sight_time: float,
	roam_speed: float,
	roam_radius: float,
	spawn_origin: Vector2,
	proximity_range: float = 150.0
) -> Dictionary:
	var detected := false
	var sees_player := false

	if player != null:
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance <= proximity_range:
			detected = true
			sees_player = has_line_of_sight(enemy.global_position, player.global_position, space)
		elif distance <= sight_range:
			detected = has_line_of_sight(enemy.global_position, player.global_position, space)
			sees_player = detected and _in_fov(enemy.global_position, facing, player.global_position, sight_fov_deg)

	match state:
		State.ROAM:
			_update_roam(enemy, delta, roam_speed, roam_radius, spawn_origin)
			if detected and player != null:
				enter_combat(enemy, player.global_position)

		State.SEARCH:
			_search_timer -= delta
			if detected and player != null:
				enter_combat(enemy, player.global_position)
			elif _search_timer <= 0.0 or enemy.global_position.distance_to(last_known_player_pos) < 20.0:
				state = State.ROAM
				_roam_pause = randf_range(0.2, 0.6)
			else:
				facing = enemy.global_position.direction_to(last_known_player_pos)

		State.COMBAT:
			if detected and player != null:
				last_known_player_pos = player.global_position
				_combat_lost_sight = lose_sight_time
				facing = enemy.global_position.direction_to(player.global_position)
			else:
				_combat_lost_sight -= delta
				if _combat_lost_sight <= 0.0:
					_enter_search()

	return {
		"detected": detected,
		"sees": sees_player,
	}


func alert_to_position(from: Vector2, world_pos: Vector2, search_duration: float = 3.0) -> void:
	last_known_player_pos = world_pos
	_search_timer = search_duration
	state = State.SEARCH
	facing = from.direction_to(world_pos)


func get_roam_velocity(enemy: CharacterBody2D, roam_speed: float) -> Vector2:
	if _roam_pause > 0.0:
		return Vector2.ZERO

	var to_target := _roam_target - enemy.global_position
	if to_target.length() < 14.0:
		_roam_pause = randf_range(0.35, 1.0)
		return Vector2.ZERO

	var dir := to_target.normalized()
	facing = dir
	return dir * roam_speed


func get_search_velocity(enemy: CharacterBody2D, speed: float) -> Vector2:
	var to_target := last_known_player_pos - enemy.global_position
	if to_target.length_squared() <= 1.0:
		return Vector2.ZERO
	facing = to_target.normalized()
	return to_target.normalized() * speed


func get_chase_velocity(enemy: CharacterBody2D, target_pos: Vector2, speed: float) -> Vector2:
	var to_target := target_pos - enemy.global_position
	if to_target.length_squared() <= 64.0:
		return Vector2.ZERO
	facing = to_target.normalized()
	return to_target.normalized() * speed


func get_combat_target(player: Node2D, detected: bool) -> Vector2:
	if detected and player != null:
		return player.global_position
	return last_known_player_pos


static func can_see_player(
	from: Vector2,
	look_dir: Vector2,
	player: Node2D,
	sight_range: float,
	sight_fov_deg: float,
	space: PhysicsDirectSpaceState2D
) -> bool:
	if player == null:
		return false
	var distance := from.distance_to(player.global_position)
	if distance <= 0.0 or distance > sight_range:
		return false
	if not has_line_of_sight(from, player.global_position, space):
		return false
	return _in_fov(from, look_dir, player.global_position, sight_fov_deg)


static func has_line_of_sight(from: Vector2, to: Vector2, space: PhysicsDirectSpaceState2D) -> bool:
	var distance := from.distance_to(to)
	if distance <= 0.0:
		return true

	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.collision_mask = ENVIRONMENT_MASK
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return true
	return hit.position.distance_to(from) >= distance - 12.0


static func _in_fov(from: Vector2, look_dir: Vector2, target: Vector2, sight_fov_deg: float) -> bool:
	if sight_fov_deg >= 359.0:
		return true
	if look_dir.length_squared() <= 0.01:
		return true
	var to_target := (target - from).normalized()
	return absf(look_dir.angle_to(to_target)) <= deg_to_rad(sight_fov_deg * 0.5)


func _update_roam(
	enemy: CharacterBody2D,
	delta: float,
	_roam_speed: float,
	roam_radius: float,
	spawn_origin: Vector2
) -> void:
	_roam_pause = maxf(_roam_pause - delta, 0.0)
	if _roam_target == Vector2.ZERO or _roam_pause > 0.0:
		if _roam_target == Vector2.ZERO:
			_pick_roam_target(enemy, roam_radius, spawn_origin)
		return

	var to_target := _roam_target - enemy.global_position
	if to_target.length() < 14.0:
		_roam_pause = randf_range(0.35, 1.0)
		_pick_roam_target(enemy, roam_radius, spawn_origin)


func _pick_roam_target(enemy: CharacterBody2D, roam_radius: float, spawn_origin: Vector2) -> void:
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(24.0, roam_radius)
	_roam_target = spawn_origin + offset
	facing = enemy.global_position.direction_to(_roam_target)


func enter_combat(enemy: CharacterBody2D, player_pos: Vector2) -> void:
	state = State.COMBAT
	last_known_player_pos = player_pos
	_combat_lost_sight = 1.25
	facing = enemy.global_position.direction_to(player_pos)


func _enter_search() -> void:
	state = State.SEARCH
	_search_timer = randf_range(2.5, 4.5)
