extends Node

signal time_updated(elapsed_seconds: float, spawners_remaining: int)
signal mission_completed

var _elapsed: float = 0.0
var _ended: bool = false


func _ready() -> void:
	add_to_group("mission_timer")
	call_deferred("_emit_initial_state")


func _emit_initial_state() -> void:
	time_updated.emit(_elapsed, _count_spawners())


func _process(delta: float) -> void:
	if _ended or get_tree().paused:
		return

	_elapsed += delta
	var spawners_remaining := _count_spawners()
	time_updated.emit(_elapsed, spawners_remaining)

	# Objectives are side missions now: they pay bonus XP and never hold the
	# level shut. The gravestones are the only thing that finishes a level, and
	# destroying the last one calls notify_level_cleared() directly.
	if spawners_remaining <= 0 and _graves_left() <= 0:
		_end_mission()


## Graves still standing. Zero on a board with none, so it cannot stall.
func _graves_left() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("gravestone_guardians"):
		if is_instance_valid(node):
			count += 1
	return count


func _count_spawners() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if is_instance_valid(node):
			count += 1
	return count


func _end_mission() -> void:
	if _ended:
		return
	_ended = true
	mission_completed.emit()

	# The run is a series of levels; clear this one and move on.
	var levels := get_tree().get_first_node_in_group("level_manager")
	if levels != null and levels.has_method("notify_level_cleared"):
		levels.notify_level_cleared()


## Called by LevelManager when a new level starts.
func reset_timer() -> void:
	_ended = false
	time_updated.emit(_elapsed, _count_spawners())


func get_elapsed_time() -> float:
	return _elapsed
