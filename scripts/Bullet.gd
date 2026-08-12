extends Area2D

@export var speed: float = 600.0
@export var lifetime: float = 2.0
@export var damage: int = 1

var direction := Vector2.RIGHT


func configure(new_speed: float, new_damage: int, new_lifetime: float) -> void:
	speed = new_speed
	damage = new_damage
	lifetime = new_lifetime


func _ready() -> void:
	add_to_group("player_bullets")
	direction = Vector2.RIGHT.rotated(global_rotation)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	_try_hit(body)


func _on_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target != null:
		_try_hit(target)


func _try_hit(target: Node) -> void:
	if target.is_in_group("enemies") and target.has_method("take_damage"):
		target.take_damage(damage)
		_spawn_hit_fx(true)
		queue_free()
		return

	if target.is_in_group("enemy_spawners") and target.has_method("take_damage"):
		target.take_damage(damage)
		_spawn_hit_fx(true)
		queue_free()
		return

	if target.is_in_group("breakable") and target.has_method("take_hit"):
		target.call_deferred("take_hit", global_position)
		_spawn_hit_fx(false)
		queue_free()
		return

	if target.has_method("take_hit"):
		target.call_deferred("take_hit", global_position)
		_spawn_hit_fx(false)
		queue_free()


func _spawn_hit_fx(enemy_hit: bool) -> void:
	var spark_color := Color(1.0, 0.85, 0.35) if enemy_hit else Color(0.85, 0.8, 0.7)
	FXManager.spawn_hit_sparks(global_position, spark_color)
	FXManager.play_sound(&"hit", -8.0 if enemy_hit else -12.0, randf_range(0.9, 1.15))
