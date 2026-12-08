extends Node

## A boss's health pool.
##
## Same signals as the ordinary Health node, so every system that already
## listens (the HUD, the death handling, kill credit) keeps working. What is
## different is the damage rule: a boss takes HALF damage from every source,
## which is how the design document buys a boss its length without a huge
## number on screen. The enrage threshold is reported so the boss can react
## once, at the moment it is crossed.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int, remaining: int)
signal died
signal enraged

@export var max_health: int = 9000
## Bosses take this share of every incoming hit.
@export var damage_taken: float = 0.5
## The share of health at which the boss enrages.
@export var enrage_at: float = 0.5

var current_health: int = 0
var _enraged: bool = false


func _ready() -> void:
	current_health = max_health


## Returns true when the hit landed, so the caller can tell a real hit from
## one that arrived during the materialisation window.
func take_damage(amount: int) -> bool:
	if amount <= 0 or current_health <= 0:
		return false

	var dealt := maxi(int(round(float(amount) * damage_taken)), 1)
	current_health = maxi(current_health - dealt, 0)
	damaged.emit(dealt, current_health)
	health_changed.emit(current_health, max_health)

	if current_health <= 0:
		died.emit()
	elif not _enraged and float(current_health) <= float(max_health) * enrage_at:
		_enraged = true
		enraged.emit()
	return true


func heal(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func is_alive() -> bool:
	return current_health > 0


func is_enraged() -> bool:
	return _enraged
