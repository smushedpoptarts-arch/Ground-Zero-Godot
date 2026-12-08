extends Node

signal health_changed(current: int, maximum: int)
signal damaged(amount: int, remaining: int)
signal died

@export var max_health: int = 50
@export var invincibility_time: float = 0.0

var current_health: int = 0
var _invincible: bool = false


func _ready() -> void:
	current_health = max_health


func take_damage(amount: int) -> bool:
	if amount <= 0 or _invincible or current_health <= 0:
		return false

	current_health = maxi(current_health - amount, 0)
	damaged.emit(amount, current_health)
	health_changed.emit(current_health, max_health)

	if current_health <= 0:
		died.emit()
	elif invincibility_time > 0.0:
		_start_invincibility()

	return true


func heal(amount: int) -> void:
	if amount <= 0 or current_health <= 0:
		return

	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func is_alive() -> bool:
	return current_health > 0


func _start_invincibility() -> void:
	_invincible = true
	await get_tree().create_timer(invincibility_time).timeout
	_invincible = false
