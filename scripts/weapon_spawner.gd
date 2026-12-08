extends Node2D

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")
const PICKUP_SCENE := preload("res://scenes/weapon_pickup.tscn")

@export var first_spawn_delay: float = 18.0
@export var respawn_min: float = 22.0
@export var respawn_max: float = 38.0
@export var town_min: Vector2 = Vector2(-500, -320)
@export var town_max: Vector2 = Vector2(500, 280)
## Guns are BOUGHT, not found: the Supply Cache is where a new gun comes from,
## so the board never hands one out. Off for the game; the dev rack in
## dev_tools is still there when a gun needs testing.
@export var enabled: bool = false
## Set by LevelManager so drops land inside the current board.
@export var board_half: Vector2 = Vector2(520, 320)

var _timer: float = 0.0
var _active: Node


func _ready() -> void:
	_timer = first_spawn_delay
	add_to_group("weapon_spawner")


## Called on each level so drops follow the board and come back promptly.
func reset_for_level(half: Vector2) -> void:
	board_half = half
	_timer = first_spawn_delay
	if _active != null and is_instance_valid(_active):
		_active.queue_free()
		_active = null


func _process(delta: float) -> void:
	if not enabled:
		return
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

	# Never the gun already in hand, and never one already picked up this run,
	# so two of the same gun can never be offered.
	var types: Array = []
	for t in [
		PlayerWeaponScript.Type.SHOTGUN,
		PlayerWeaponScript.Type.ROCKET,
		PlayerWeaponScript.Type.FLAMETHROWER,
		PlayerWeaponScript.Type.PISTOL,
	]:
		if _player_has(t):
			continue
		types.append(t)
	if types.is_empty():
		return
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


## True when the player is already carrying this gun.
func _player_has(weapon_type: int) -> bool:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return false
	var weapon := player.get_node_or_null("PlayerWeapon")
	if weapon == null:
		return false
	if weapon.get("current_type") == weapon_type:
		return true
	var owned: Array = weapon.get("owned")
	return owned.has(weapon_type)


func _pick_position(player: Node2D) -> Vector2:
	if player == null:
		return Vector2(
			randf_range(-board_half.x, board_half.x),
			randf_range(-board_half.y, board_half.y)
		)

	for _attempt in 24:
		var angle := randf() * TAU
		var dist := randf_range(110.0, 260.0)
		var candidate := player.global_position + Vector2.from_angle(angle) * dist
		candidate.x = clampf(candidate.x, -board_half.x + 80.0, board_half.x - 80.0)
		candidate.y = clampf(candidate.y, -board_half.y + 80.0, board_half.y - 80.0)
		if candidate.distance_to(player.global_position) >= 90.0:
			return candidate

	return player.global_position + Vector2.from_angle(randf() * TAU) * 140.0
