extends Area2D

@export var speed: float = 340.0
@export var lifetime: float = 3.0
@export var explosion_radius: float = 72.0

var direction := Vector2.RIGHT
var _damage: int = 4
var _exploded: bool = false


func _ready() -> void:
	add_to_group("player_bullets")
	direction = Vector2.RIGHT.rotated(global_rotation)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(_explode)


func set_damage(amount: int) -> void:
	_damage = maxi(amount, 1)


func configure(_speed: float, damage: int, _lifetime: float) -> void:
	set_damage(damage)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.0, Color(0.85, 0.35, 0.15))
	draw_circle(Vector2(4, 0), 3.0, Color(0.95, 0.55, 0.2))


func _on_body_entered(_body: Node2D) -> void:
	_explode()


func _on_area_entered(_area: Area2D) -> void:
	_explode()


func _explode() -> void:
	if _exploded or not is_inside_tree():
		return
	_exploded = true
	monitoring = false
	FXManager.spawn_hit_sparks(global_position, Color(1.0, 0.45, 0.2))
	FXManager.play_sound(&"gunshot", 0.0, 0.45)
	FXManager.screen_shake(6.0, 0.2)

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) <= explosion_radius:
			if node.has_method("take_damage"):
				node.take_damage(_damage)

	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) <= explosion_radius:
			if node.has_method("take_damage"):
				node.take_damage(_damage)

	for node in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) <= explosion_radius:
			if node.has_method("take_hit"):
				node.call_deferred("take_hit", global_position)

	queue_free()
