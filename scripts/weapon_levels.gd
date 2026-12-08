extends Node

## Per-weapon progression.
##
## Every gun levels on its own. Killing something with the rifle feeds the
## rifle and nothing else, so a run where you pour everything into the shotgun
## is a different run from one that maxes the rifle. That is the replayability.
##
## The numbers, per weapon, for Lv1..Lv5:
##   damage    x1.5 per step  (x5.06 across the whole run)
##   fire rate x1.2 per step  (x2.07 across the whole run)
##   pierce    +1 / +2 / +4 / +8, added step by step
##
## Deliberately NOT the GDD's x2 per step: x16 damage by Lv5 one-shots the map
## and the risk disappears. x1.5 keeps the growth obvious without flattening it.

signal weapon_level_changed(weapon_type: int, new_level: int)

const MAX_LEVEL := 5

## Damage multiplier per level step.
const DAMAGE_STEP := 1.5
## Fire-rate multiplier per level step.
const RATE_STEP := 1.2
## Pierce added at each step, indexed by the level being reached (2..5).
const PIERCE_STEPS := [1, 2, 4, 8]

## XP needed to go from level N to N+1, indexed by current level (1..4).
const XP_TO_NEXT := [60, 140, 260, 440]

var levels: Dictionary = {}
var xp: Dictionary = {}


## Register a weapon as owned. Every gun starts at Lv1, the rifle included:
## the player should feel each one grow, not start mid-way up.
func register(weapon_type: int) -> void:
	if not levels.has(weapon_type):
		levels[weapon_type] = 1
	if not xp.has(weapon_type):
		xp[weapon_type] = 0


func get_level(weapon_type: int) -> int:
	return int(levels.get(weapon_type, 1))


func is_maxed(weapon_type: int) -> bool:
	return get_level(weapon_type) >= MAX_LEVEL


## Damage multiplier for a weapon at its current level. Lv1 is 1.0.
func damage_multiplier(weapon_type: int) -> float:
	return pow(DAMAGE_STEP, float(get_level(weapon_type) - 1))


## Fire-rate multiplier for a weapon at its current level. Lv1 is 1.0.
func rate_multiplier(weapon_type: int) -> float:
	return pow(RATE_STEP, float(get_level(weapon_type) - 1))


## Total pierce this weapon has earned through its own levels.
func pierce_bonus(weapon_type: int) -> int:
	var total := 0
	var level := get_level(weapon_type)
	for i in range(1, level):
		# PIERCE_STEPS[0] is what you get reaching Lv2, and so on.
		if i - 1 < PIERCE_STEPS.size():
			total += int(PIERCE_STEPS[i - 1])
	return total


func xp_to_next(weapon_type: int) -> int:
	var level := get_level(weapon_type)
	if level >= MAX_LEVEL:
		return 0
	return int(XP_TO_NEXT[clampi(level - 1, 0, XP_TO_NEXT.size() - 1)])


func xp_into_level(weapon_type: int) -> int:
	return int(xp.get(weapon_type, 0))


## Credit a kill to the gun that made it. Returns true if it levelled up.
func add_kill_xp(weapon_type: int, amount: int) -> bool:
	register(weapon_type)
	if is_maxed(weapon_type):
		return false

	xp[weapon_type] = int(xp[weapon_type]) + maxi(amount, 0)
	var levelled := false
	while not is_maxed(weapon_type):
		var need := xp_to_next(weapon_type)
		if need <= 0 or int(xp[weapon_type]) < need:
			break
		xp[weapon_type] = int(xp[weapon_type]) - need
		levels[weapon_type] = get_level(weapon_type) + 1
		levelled = true
		if is_maxed(weapon_type):
			# Do not carry dead XP past the cap.
			xp[weapon_type] = 0

	if levelled:
		weapon_level_changed.emit(weapon_type, get_level(weapon_type))
	return levelled


## A readable one-liner for the HUD: "Lv3  140/260".
func progress_text(weapon_type: int) -> String:
	var level := get_level(weapon_type)
	if level >= MAX_LEVEL:
		return "Lv%d  MAX" % level
	return "Lv%d  %d/%d" % [level, xp_into_level(weapon_type), xp_to_next(weapon_type)]
