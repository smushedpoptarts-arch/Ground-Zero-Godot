extends Node

## Objective system. Instead of "destroy all gravestones" every time, each
## level gives you a set of missions with a reason attached. The level is only
## clear once its objectives are met.
##
## Two rules keep the missions honest:
##  * A mission never asks for more than the board can supply. Grave counts are
##    read from the live layout, and kill counts are capped at the enemies the
##    board can actually spawn in the time it has.
##  * Every level mixes at least one "where you go" mission with one "how you
##    fight" mission, so the level asks something different each time.

signal objective_added(objective: Dictionary)
signal objective_progress(objective: Dictionary)
signal objective_completed(objective: Dictionary)
signal all_objectives_completed

## Kinds of objective the tracker can measure.
##  graves    - destroy N gravestones
##  purge     - kill N enemies of any kind
##  survive   - stay alive for N seconds (does not need kills)
##  hunt      - kill N of a specific enemy type
##  guardian  - kill N guardians (the shielded obelisks)
##  blackhole - kill N black hole guardians
##  level     - reach the end of the level's timer
const KIND_GRAVES := "graves"
const KIND_PURGE := "purge"
const KIND_SURVIVE := "survive"
const KIND_HUNT := "hunt"
const KIND_GUARDIAN := "guardian"
const KIND_BLACKHOLE := "blackhole"

## Every mission is at most this many at once. More than three is noise on the
## HUD and the player stops reading them.
const MAX_OBJECTIVES := 3

var _objectives: Array[Dictionary] = []
var _elapsed: float = 0.0
var _active: bool = false


func _ready() -> void:
	add_to_group("objectives")


func setup(level_config: Dictionary, level_number: int) -> void:
	_objectives.clear()
	_elapsed = 0.0
	_active = true

	for def in build_for_level(level_config, level_number):
		var objective: Dictionary = def.duplicate()
		objective["progress"] = 0.0
		objective["done"] = false
		_objectives.append(objective)
		objective_added.emit(objective)


## How many gravestones this level actually has. Read from the layout so a
## mission can never ask for more graves than the level placed.
func _count_graves(config: Dictionary) -> int:
	var layout := get_tree().get_first_node_in_group("spawner_layout")
	if layout != null and layout.get("graves_by_type") != null:
		var by_type: Dictionary = layout.get("graves_by_type")
		var total := 0
		for key in by_type:
			total += int(by_type[key])
		if total > 0:
			return total
	# Fall back to the config if the layout is not in the tree yet.
	return int(config.get("spawners_per_type", 2)) * 4


## How many of one enemy type the board can put in front of the player, roughly.
## Used to cap hunt targets so a mission can never be unreachable.
func _max_kills_of_type(config: Dictionary, type_hint: String) -> int:
	var layout := get_tree().get_first_node_in_group("spawner_layout")
	var per_type := int(config.get("spawners_per_type", 2))
	var max_alive := 4
	if layout != null:
		per_type = int(layout.get("spawners_per_type"))
		for def in layout.get("SPAWNER_DEFS"):
			if String(def["label"]).to_lower() == type_hint:
				max_alive = int(def["max_alive"])
				break
	# Each grave replaces its dead on its own timer; over a couple of minutes
	# that is plenty. This is only a sanity cap, not a prediction.
	return maxi(per_type * max_alive * 6, 12)


## The mission list for a level.
##
## The shape of a level, from 1 to 10:
##  1-2  learn the loop: break the graves, thin the horde
##  3-4  the level asks you to stand your ground as well as clear it
##  5    the guardians arrive: the first mission you cannot rush
##  6-10 the roster creatures join, and the missions split into a purge, an
##       elite hunt and a guardian break
func build_for_level(config: Dictionary, level_number: int) -> Array[Dictionary]:
	var graves: int = _count_graves(config)
	var guardians: int = int(config.get("guardians", 0))
	var blackholes: int = int(config.get("blackholes", 0))
	var list: Array[Dictionary] = []

	match level_number:
		1:
			list.append({
				"kind": KIND_GRAVES,
				"target": float(graves),
				"title": "Break the Ground",
				"detail": "Destroy all %d gravestones" % graves,
			})
			list.append({
				"kind": KIND_PURGE,
				"target": 15.0,
				"title": "Learn to Shoot",
				"detail": "Kill 15 of the risen",
			})
		2:
			list.append({
				"kind": KIND_GRAVES,
				"target": float(graves),
				"title": "Clear the Outskirts",
				"detail": "Destroy all %d gravestones" % graves,
			})
			list.append({
				"kind": KIND_HUNT,
				"target": float(mini(8, _max_kills_of_type(config, "runner"))),
				"enemy_group": "runner",
				"title": "Cull the Runners",
				"detail": "Kill 8 runners before they reach you",
			})
		3:
			list.append({
				"kind": KIND_GRAVES,
				"target": float(graves),
				"title": "Silence the Boneyard",
				"detail": "Destroy all %d gravestones" % graves,
			})
			list.append({
				"kind": KIND_SURVIVE,
				"target": 90.0,
				"title": "Hold the Line",
				"detail": "Survive 1:30 without falling",
			})
		4:
			list.append({
				"kind": KIND_PURGE,
				"target": float(mini(70, _max_kills_of_type(config, "regular"))),
				"title": "Purge the Streets",
				"detail": "Kill 70 of the risen",
			})
			list.append({
				"kind": KIND_GRAVES,
				"target": float(graves),
				"title": "Raze the Graveyards",
				"detail": "Destroy all %d gravestones" % graves,
			})
		5:
			list.append({
				"kind": KIND_GRAVES,
				"target": float(graves),
				"title": "Break the Graves",
				"detail": "Destroy all %d gravestones" % graves,
			})
			list.append({
				"kind": KIND_GUARDIAN,
				"target": float(maxi(guardians, 1)),
				"title": "Kill the Guardians",
				"detail": "The obelisks shield their graves — kill them first",
			})
		_:
			# Levels 6-10: the roster creatures are on the board, so the
			# missions split into horde, elite and guardian work.
			var elite_target := mini(4 + level_number - 6, 10)
			list.append({
				"kind": KIND_PURGE,
				"target": float(mini(60 + level_number * 20, _max_kills_of_type(config, "regular"))),
				"title": "Purge the District",
				"detail": "Kill %d of the risen" % mini(60 + level_number * 20, _max_kills_of_type(config, "regular")),
			})
			list.append({
				"kind": KIND_GRAVES,
				"target": float(graves),
				"title": "Raze the Graveyards",
				"detail": "Destroy all %d gravestones" % graves,
			})
			if guardians > 0:
				list.append({
					"kind": KIND_GUARDIAN,
					"target": float(guardians),
					"title": "Break the Shield",
					"detail": "Kill all %d guardians" % guardians,
				})
			else:
				list.append({
					"kind": KIND_HUNT,
					"target": float(elite_target),
					"enemy_group": "brute",
					"title": "Break the Brutes",
					"detail": "Kill %d brutes" % elite_target,
				})

	# Never more than the HUD can show without becoming noise.
	if list.size() > MAX_OBJECTIVES:
		list = list.slice(0, MAX_OBJECTIVES)
	return list


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta

	var all_done := true
	for objective in _objectives:
		if objective["done"]:
			continue
		if objective["kind"] == KIND_SURVIVE:
			objective["progress"] = _elapsed
			objective_progress.emit(objective)
			if _elapsed >= float(objective["target"]):
				_complete(objective)
		if not objective["done"]:
			all_done = false

	if all_done and not _objectives.is_empty():
		_active = false
		all_objectives_completed.emit()


## Call from anything that destroys a gravestone.
func notify_grave_destroyed() -> void:
	_add_progress(KIND_GRAVES, 1.0)


## Call from anything that kills an enemy. `type_hint` lets hunts narrow down.
func notify_enemy_killed(type_hint: String = "") -> void:
	_add_progress(KIND_PURGE, 1.0)
	if type_hint != "":
		for objective in _objectives:
			if objective["done"]:
				continue
			if objective["kind"] == KIND_HUNT and objective.get("enemy_group", "") == type_hint:
				_add_to(objective, 1.0)


## Call when a guardian is killed, so the guardian mission can count it.
func notify_guardian_killed(is_blackhole: bool = false) -> void:
	_add_progress(KIND_GUARDIAN, 1.0)
	if is_blackhole:
		_add_progress(KIND_BLACKHOLE, 1.0)


func _add_progress(kind: String, amount: float) -> void:
	for objective in _objectives:
		if objective["done"]:
			continue
		if objective["kind"] == kind:
			_add_to(objective, amount)


func _add_to(objective: Dictionary, amount: float) -> void:
	objective["progress"] = float(objective["progress"]) + amount
	objective_progress.emit(objective)
	if float(objective["progress"]) >= float(objective["target"]):
		_complete(objective)


func _complete(objective: Dictionary) -> void:
	objective["done"] = true
	objective["progress"] = objective["target"]
	objective_completed.emit(objective)


func objectives() -> Array[Dictionary]:
	return _objectives


func is_clear() -> bool:
	if _objectives.is_empty():
		return false
	for objective in _objectives:
		if not objective["done"]:
			return false
	return true
