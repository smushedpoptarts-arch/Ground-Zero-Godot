extends Node2D

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")
const PICKUP_SCENE := preload("res://scenes/weapon_pickup.tscn")

@export var first_spawn_delay: float = 18.0
@export var respawn_min: float = 22.0
@export var respawn_max: float = 38.0
@export var town_min: Vector2 = Vector2(-500, -320)
@export var town_max: Vector2 = Vector2(500, 280)

var _timer: float = 0.0
var _active: Node


func _ready() -> void:
	_timer = first_spawn_delay


func _process(delta: float) -> void:
	if _active != null and not is_instance_valid(_active):
		_active = null
	if _active != null:
		return

	_timer -= delta
	if _timer > 0.0:
		return

	_timer = randf_range(respawn_min, respawn_max)
	_spawn_pickup()


func _spawn_pickup() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var pos := _pick_position(player)
	if pos == Vector2.ZERO:
		_timer = 8.0
		return

	var types := [
		PlayerWeaponScript.Type.SHOTGUN,
		PlayerWeaponScript.Type.ROCKET,
		PlayerWeaponScript.Type.FLAMETHROWER,
	]
	var pickup := PICKUP_SCENE.instantiate()
	pickup.weapon_type = types[randi() % types.size()]

	var parent := get_tree().current_scene.get_node_or_null("Pickups")
	if parent == null:
		parent = get_tree().current_scene
	parent.add_child(pickup)
	pickup.global_position = pos
	pickup.z_index = 20
	_active = pickup
	FXManager.spawn_weapon_pickup_ping(pos)


func _pick_position(player: Node2D) -> Vector2:
	if player == null:
		return Vector2(
			randf_range(town_min.x, town_max.x),
			randf_range(town_min.y, town_max.y)
		)

	for _attempt in 24:
		var angle := randf() * TAU
		var dist := randf_range(110.0, 260.0)
		var candidate := player.global_position + Vector2.from_angle(angle) * dist
		candidate.x = clampf(candidate.x, town_min.x, town_max.x)
		candidate.y = clampf(candidate.y, town_min.y, town_max.y)
		if candidate.distance_to(player.global_position) >= 90.0:
			return candidate

	return player.global_position + Vector2.from_angle(randf() * TAU) * 140.0
