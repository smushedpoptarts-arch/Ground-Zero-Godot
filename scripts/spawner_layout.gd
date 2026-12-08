extends Node2D

const SpawnerScene = preload("res://scenes/enemy_grave_spawner.tscn")
const GuardianScene = preload("res://scenes/enemies/gravestone_guardian.tscn")
const BlackHoleScene = preload("res://scenes/enemies/blackhole_guardian.tscn")
const Roster = preload("res://scripts/enemy_roster.gd")
## The current level number, so the roster knows which creatures have joined.
var level_number: int = 1

const SPAWNER_DEFS: Array[Dictionary] = [
	{
		"label": "Regular",
		"scene": preload("res://scenes/enemies/regular_enemy.tscn"),
		"source_enemy_hp": 30,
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
		"source_enemy_hp": 30,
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
		"source_enemy_hp": 20,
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
		"source_enemy_hp": 50,
		"grave_style": "brute",
		"spawn_interval": 8.0,
		"max_alive": 2,
		"initial_delay": 5.0,
		"spawn_radius": 85.0,
		"min_player_distance": 260.0,
	},
]

@export var spawners_per_type: int = 2

## Every grave still standing, by its type label ("Regular", "Runner", ...).
## The objectives read this so a level can never ask for more graves than exist.
var graves_by_type: Dictionary = {}
@export var town_min: Vector2 = Vector2(-520, -340)
@export var town_max: Vector2 = Vector2(520, 300)
@export var min_spawner_separation: float = 200.0
@export var layout_seed: int = 0


## How many gravestones get a guardian standing over them. Level 1 gets none,
## so the player meets the mechanic once they know how a graveyard works.
@export var guardian_count: int = 0
## How close the guardian stands to the grave it shields.
@export var guardian_offset: float = 62.0
## How many graves get a BLACK HOLE over them. These are the guardians' quicker,
## longer-reaching cousins, and they only start turning up later in the run.
@export var blackhole_count: int = 0

@export var auto_build: bool = false


func _ready() -> void:
	add_to_group("spawner_layout")
	# LevelManager calls rebuild() so the board matches the level config.
	if auto_build:
		rebuild()


## Wipe the graves and lay out a fresh board. Called on load and on level up.
func rebuild() -> void:
	for child in get_children():
		child.queue_free()

	var rng := RandomNumberGenerator.new()
	if layout_seed != 0:
		rng.seed = layout_seed
	else:
		rng.randomize()

	var used_positions: Array[Vector2] = []
	var graves: Array[Node] = []
	graves_by_type.clear()
	# The four base graveyard types, then whatever the roster has unlocked by
	# this level. Levels 1-5 unlock nothing extra, so their boards are the same
	# as they always were.
	var defs: Array[Dictionary] = []
	defs.append_array(SPAWNER_DEFS)
	defs.append_array(_roster_defs())
	for def in defs:
		var label: String = def["label"]
		graves_by_type[label] = spawners_per_type
		for index in spawners_per_type:
			var pos := _pick_spawner_position(rng, used_positions)
			used_positions.append(pos)
			graves.append(_create_spawner(def, index + 1, pos))

	# Obelisks take the first pick of graves, then black holes take theirs from
	# what is left, so one grave never ends up with two guardians.
	var taken := _place_guardians(rng, graves, guardian_count, GuardianScene)
	_place_guardians(rng, graves, blackhole_count, BlackHoleScene, taken)


## Turn every roster creature unlocked at this level into a spawner definition.
## Same shape as SPAWNER_DEFS, so nothing downstream needs to know the
## difference: a roster creature is just another grave with its own look.
func _roster_defs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for entry in Roster.enemies_for_level(level_number):
		var scene: PackedScene = Roster.scene_for(entry)
		if scene == null:
			continue
		var sheet := String(entry["sheet"])
		if seen.has(sheet):
			continue
		seen[sheet] = true
		out.append({
			"label": String(entry["name"]),
			"scene": scene,
			"source_enemy_hp": int(entry["hp"]),
			"grave_style": "regular",
			"spawn_interval": 6.0,
			"max_alive": 2,
			"initial_delay": 3.5,
			"spawn_radius": 90.0,
			"min_player_distance": 240.0,
			# Read by enemy_grave_spawner.gd: which sheet to draw this creature
			# from, and what tint to lay over it.
			"sheet": sheet,
			"tint": entry.get("tint", Color.WHITE),
		})
	return out


## Stand a guardian over some of the graves. The guardian shields its grave, so
## the player has to break the guardian before the grave will take damage.
## Stand guardians over some of the graves. Returns the graves it used, so a
## second call can skip them.
func _place_guardians(
	rng: RandomNumberGenerator,
	graves: Array[Node],
	count: int,
	scene: PackedScene,
	skip: Array[Node] = []
) -> Array[Node]:
	var used: Array[Node] = []
	if count <= 0 or graves.is_empty():
		return used

	# Shuffle so it is not always the same graves that are guarded.
	var pool: Array[Node] = []
	for grave in graves:
		if is_instance_valid(grave) and not skip.has(grave):
			pool.append(grave)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var placed := 0
	for grave in pool:
		if placed >= count:
			break
		if not is_instance_valid(grave):
			continue
		_create_guardian(grave, rng, scene)
		used.append(grave)
		placed += 1
	return used


func _create_guardian(grave: Node, rng: RandomNumberGenerator, scene: PackedScene) -> void:
	var guardian: CharacterBody2D = scene.instantiate()
	guardian.name = "%s_%s" % ["BlackHole" if scene == BlackHoleScene else "Guardian", grave.name]
	var angle := rng.randf() * TAU
	guardian.position = grave.position + Vector2.from_angle(angle) * guardian_offset
	# The guardian is the one that holds the shield up, so it owns the link.
	# Set it before add_child so _ready() already knows what it is guarding.
	guardian.shielded_grave = grave
	add_child(guardian)
	# Only scale it once it is in the tree: apply_difficulty touches $Health.
	if guardian.has_method("apply_difficulty"):
		guardian.apply_difficulty(DifficultyManager.get_level())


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
		if _in_water(candidate):
			continue
		var too_close := false
		for existing in used:
			if candidate.distance_to(existing) < min_spawner_separation:
				too_close = true
				break
		if not too_close:
			return candidate

	# Nothing free after 40 tries. Sweep the town on a grid for the first spot
	# that is dry and far enough from the other graves, so a grave can never be
	# placed somewhere unreachable.
	var steps := 24
	for gx in steps:
		for gy in steps:
			var candidate := Vector2(
				lerpf(town_min.x, town_max.x, float(gx) / float(steps - 1)),
				lerpf(town_min.y, town_max.y, float(gy) / float(steps - 1))
			)
			if candidate.distance_to(player_pos) < 200.0 or _in_water(candidate):
				continue
			var blocked := false
			for existing in used:
				if candidate.distance_to(existing) < min_spawner_separation:
					blocked = true
					break
			if not blocked:
				return candidate

	# Last resort: closer together than we would like, but still dry and valid.
	for gx in steps:
		for gy in steps:
			var candidate := Vector2(
				lerpf(town_min.x, town_max.x, float(gx) / float(steps - 1)),
				lerpf(town_min.y, town_max.y, float(gy) / float(steps - 1))
			)
			if not _in_water(candidate):
				return candidate

	return Vector2.ZERO


## Graves must never sit in the river.
func _in_water(pos: Vector2) -> bool:
	var city := get_tree().current_scene.get_node_or_null("City") if get_tree().current_scene != null else null
	if city == null or not city.get("has_water"):
		return false
	var rect: Rect2 = city.get("water_rect")
	return rect.has_point(pos)


func _create_spawner(def: Dictionary, index: int, pos: Vector2) -> Node:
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
	# A roster creature carries its own sheet and tint; the four base types
	# carry neither, so they keep drawing exactly what they always did.
	if def.has("sheet"):
		spawner.enemy_sheet = String(def["sheet"])
		spawner.enemy_tint = def.get("tint", Color.WHITE)
	add_child(spawner)
	return spawner
