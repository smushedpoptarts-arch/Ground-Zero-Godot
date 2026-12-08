extends Node2D

## Spawns hunters just OUTSIDE the camera, all the time, for the whole level.
##
## These are deliberately not gravestones. A gravestone is a spawner you can
## kill; this one never stops, so clearing every gravestone still leaves the map
## dangerous. It picks a point beyond the edge of what the player can see and
## drops one enemy there, so nothing ever pops into view.

@export var enemy_scenes: Array[PackedScene] = []
@export var enabled: bool = true
## Seconds between spawns. Lower is nastier.
@export var spawn_interval: float = 5.0
## Never let more than this many hunters be alive at once.
@export var max_alive: int = 8
## How far outside the visible edge to place the spawn, in pixels.
@export var edge_margin: float = 80.0
## Minimum gap between a new hunter and any other enemy.
@export var min_separation: float = 90.0
@export var initial_delay: float = 4.0

var _timer: float = 0.0
var _spawned: Array[Node] = []


func _ready() -> void:
	add_to_group("offscreen_spawners")
	_timer = initial_delay


func _process(delta: float) -> void:
	if not enabled:
		return
	_cleanup()

	_timer -= delta
	if _timer > 0.0:
		return
	_timer = spawn_interval * DifficultyManager.spawn_interval_multiplier()

	if _spawned.size() >= max_alive:
		return
	_spawn_one()


func alive_count() -> int:
	_cleanup()
	return _spawned.size()


func _spawn_one() -> void:
	if enemy_scenes.is_empty():
		return
	var scene: PackedScene = enemy_scenes[randi() % enemy_scenes.size()]
	if scene == null:
		return

	var pos := _pick_offscreen_position()
	if pos == Vector2.INF:
		return

	var enemy := scene.instantiate()
	enemy.global_position = pos

	var parent := get_tree().current_scene.get_node_or_null("Enemies")
	if parent == null:
		parent = get_tree().current_scene
	parent.add_child(enemy)

	if enemy.has_method("apply_difficulty"):
		enemy.apply_difficulty(DifficultyManager.get_level())
	# Deliberately NO assign_home_spawner(): hunters must roam the whole map.

	_spawned.append(enemy)


## A point just past the camera edge, far enough away to be off-screen.
func _pick_offscreen_position() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return Vector2.INF

	var view := _visible_world_rect(player)
	for _attempt in 24:
		var angle := randf() * TAU
		var dir := Vector2.from_angle(angle)
		# Push out past the rectangle edge along that direction.
		var reach := _distance_to_rect_edge(dir, view)
		var dist := reach + edge_margin + randf_range(0.0, 120.0)
		var candidate := player.global_position + dir * dist
		if _is_far_from_other_enemies(candidate, min_separation):
			return candidate

	return Vector2.INF


## The part of the world the player can currently see.
func _visible_world_rect(player: Node2D) -> Rect2:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		# No camera: fall back to a generous box so we still spawn off-screen.
		var fallback := 900.0
		return Rect2(player.global_position - Vector2(fallback, fallback), Vector2(fallback * 2.0, fallback * 2.0))

	var size := get_viewport_rect().size / camera.zoom
	var center := camera.get_screen_center_position()
	return Rect2(center - size * 0.5, size)


## Distance along `dir` from the rect centre until it leaves the rect.
func _distance_to_rect_edge(dir: Vector2, rect: Rect2) -> float:
	var half := rect.size * 0.5
	var dx := absf(dir.x)
	var dy := absf(dir.y)
	# Avoid dividing by ~0 on the pure axes.
	var tx := half.x / dx if dx > 0.0001 else INF
	var ty := half.y / dy if dy > 0.0001 else INF
	var t: float = minf(tx, ty)
	return t if is_finite(t) else maxf(half.x, half.y)


func _is_far_from_other_enemies(pos: Vector2, min_dist: float) -> bool:
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(pos) < min_dist:
			return false
	return true


func _cleanup() -> void:
	for i in range(_spawned.size() - 1, -1, -1):
		if not is_instance_valid(_spawned[i]):
			_spawned.remove_at(i)
