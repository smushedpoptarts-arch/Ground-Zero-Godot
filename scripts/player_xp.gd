extends Node

signal xp_changed(current: int, needed: int, level: int)
signal leveled_up(new_level: int)

@export var base_xp_to_level: int = 25
@export var level_xp_growth: float = 1.35

var level: int = 1
var current_xp: int = 0
var xp_to_next: int = 25


func _ready() -> void:
	xp_to_next = _xp_needed_for_level(level)
	xp_changed.emit(current_xp, xp_to_next, level)


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	while current_xp >= xp_to_next:
		current_xp -= xp_to_next
		level += 1
		xp_to_next = _xp_needed_for_level(level)
		leveled_up.emit(level)
	xp_changed.emit(current_xp, xp_to_next, level)


func _xp_needed_for_level(lvl: int) -> int:
	return int(round(base_xp_to_level * pow(level_xp_growth, lvl - 1)))
