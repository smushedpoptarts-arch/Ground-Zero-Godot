extends Node

signal stats_changed

var damage_bonus: int = 0
var move_speed_mult: float = 1.0
var fire_rate_mult: float = 1.0

const UPGRADE_POOL: Array[Dictionary] = [
	{"id": "health", "label": "+1 Max HP", "detail": "Raise health cap and heal 1"},
	{"id": "speed", "label": "+8% Move Speed", "detail": "Run faster"},
	{"id": "damage", "label": "+1 Damage", "detail": "Hit harder"},
	{"id": "fire_rate", "label": "+12% Fire Rate", "detail": "Shoot faster"},
	{"id": "vitality", "label": "+2 Max HP", "detail": "Big health boost"},
]


func get_damage(base: int) -> int:
	return base + damage_bonus


func get_move_speed(base: float) -> float:
	return base * move_speed_mult


func get_fire_rate_multiplier() -> float:
	return fire_rate_mult


func roll_upgrade_choices(count: int = 3) -> Array[Dictionary]:
	var pool := UPGRADE_POOL.duplicate()
	pool.shuffle()
	return pool.slice(0, mini(count, pool.size()))


func apply_upgrade(upgrade_id: String, health: Node) -> void:
	match upgrade_id:
		"health":
			health.max_health += 1
			health.heal(1)
		"vitality":
			health.max_health += 2
			health.heal(2)
		"speed":
			move_speed_mult += 0.08
		"damage":
			damage_bonus += 1
		"fire_rate":
			fire_rate_mult += 0.12
	stats_changed.emit()
