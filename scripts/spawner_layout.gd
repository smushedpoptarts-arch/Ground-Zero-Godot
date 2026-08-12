extends Node2D

const SpawnerScene = preload("res://scenes/enemy_grave_spawner.tscn")

const SPAWNER_DEFS: Array[Dictionary] = [
	{
		"label": "Regular",
		"scene": preload("res://scenes/enemies/regular_enemy.tscn"),
		"source_enemy_hp": 3,
		"grave_style": "regular",
		"spawn_interval": 4.0,
		"max_alive": 4,
		"initial_delay": 0.5,
		"spawn_radius": 90.0,
		"min_player_distance": 240.0,
	},
	{
		"label": "Ranged",
		"scene": preload("res://scenes/enemies/ranged_enemy.tscn"),
		"source_enemy_hp": 3,
		"grave_style": "ranged",
		"spawn_interval": 5.5,
		"max_alive": 3,
		"initial_delay": 2.0,
		"spawn_radius": 90.0,
		"min_player_distance": 240.0,
	},
	{
		"label": "Runner",
		"scene": preload("res://scenes/enemies/runner_enemy.tscn"),
		"source_enemy_hp": 2,
		"grave_style": "runner",
		"spawn_interval": 4.5,
		"max_alive": 3,
		"initial_delay": 3.0,
		"spawn_radius": 95.0,
		"min_player_distance": 220.0,
	},
	{
		"label": "Brute",
		"scene": preload("res://scenes/enemies/brute_enemy.tscn"),
		"source_enemy_hp": 5,
		"grave_style": "brute",
		"spawn_interval": 8.0,
		"max_alive": 2,
		"initial_delay": 5.0,
		"spawn_radius": 85.0,
		"min_player_distance": 260.0,
	},
]

@export var spawners_per_type: int = 2
@export var town_min: Vector2 = Vector2(-520, -340)
@export var town_max: Vector2 = Vector2(520, 300)
@export var min_spawner_separation: float = 200.0
@export var layout_seed: int = 0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	if layout_seed != 0:
		rng.seed = layout_seed
	else:
		rng.randomize()

	var used_positions: Array[Vector2] = []
	for def in SPAWNER_DEFS:
		for index in spawners_per_type:
			var pos := _pick_spawner_position(rng, used_positions)
			used_positions.append(pos)
			_create_spawner(def, index + 1, pos)


func _pick_spawner_position(rng: RandomNumberGenerator, used: Array[Vector2]) -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var player_pos := player.global_position if player != null else Vector2.ZERO

	for _attempt in 40:
		var candidate := Vector2(
			rng.randf_range(town_min.x, town_max.x),
			rng.randf_range(town_min.y, town_max.y)
		)
		if candidate.distance_to(player_pos) < 200.0:
			continue
		var too_close := false
		for existing in used:
			if candidate.distance_to(existing) < min_spawner_separation:
				too_close = true
				break
		if not too_close:
			return candidate

	return Vector2(
		rng.randf_range(town_min.x, town_max.x),
		rng.randf_range(town_min.y, town_max.y)
	)


func _create_spawner(def: Dictionary, index: int, pos: Vector2) -> void:
	var spawner: StaticBody2D = SpawnerScene.instantiate()
	spawner.name = "%sSpawner%d" % [def["label"], index]
	spawner.position = pos
	spawner.enemy_scene = def["scene"]
	spawner.source_enemy_hp = def["source_enemy_hp"]
	spawner.grave_style = def["grave_style"]
	spawner.spawn_interval = def["spawn_interval"]
	spawner.max_alive = def["max_alive"]
	spawner.initial_delay = def["initial_delay"] + float(index - 1) * 0.75
	spawner.spawn_radius = def["spawn_radius"]
	spawner.min_player_distance = def["min_player_distance"]
	add_child(spawner)
