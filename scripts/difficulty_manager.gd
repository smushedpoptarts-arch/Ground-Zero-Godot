extends Node

## Tracks player level and exposes scaling for spawners + enemies.

signal level_changed(level: int)

var player_level: int = 1

## Per-level scaling set by LevelManager, stacked on top of the player-level
## scaling below.
var level_hp_scale: float = 1.0
var level_damage_scale: float = 1.0
var level_speed_scale: float = 1.0


func set_level_scale(hp: float, damage: float, speed: float) -> void:
	level_hp_scale = maxf(hp, 0.1)
	level_damage_scale = maxf(damage, 0.1)
	level_speed_scale = maxf(speed, 0.1)


func _ready() -> void:
	call_deferred("_bind_player")


func _bind_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.has_node("PlayerXP"):
		return
	var xp: Node = player.get_node("PlayerXP")
	player_level = xp.level
	xp.leveled_up.connect(_on_leveled_up)
	xp.xp_changed.connect(_on_xp_changed)


func _on_leveled_up(level: int) -> void:
	player_level = level
	level_changed.emit(level)


func _on_xp_changed(_current: int, _needed: int, level: int) -> void:
	player_level = level


func get_level() -> int:
	return player_level


func health_multiplier() -> float:
	return (1.0 + (player_level - 1) * 0.14) * level_hp_scale


func speed_multiplier() -> float:
	return (1.0 + (player_level - 1) * 0.05) * level_speed_scale


func damage_multiplier() -> float:
	return (1.0 + (player_level - 1) * 0.1) * level_damage_scale


func spawn_interval_multiplier() -> float:
	return maxf(0.45, 1.0 - (player_level - 1) * 0.06)


func max_alive_bonus() -> int:
	return int(maxf(player_level - 1, 0) / 2.0)


func sight_range_multiplier() -> float:
	return 1.0 + (player_level - 1) * 0.04
