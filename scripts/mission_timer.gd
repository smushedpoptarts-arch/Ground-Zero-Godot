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

	if spawners_remaining <= 0:
		_end_mission()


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


func get_elapsed_time() -> float:
	return _elapsed
