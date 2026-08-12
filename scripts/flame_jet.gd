extends Area2D

@export var flame_range: float = 110.0
@export var cone_deg: float = 42.0
@export var tick_rate: float = 0.12

var _damage: int = 1
var _tick: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false


func set_damage(amount: int) -> void:
	_damage = maxi(amount, 1)


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		queue_free()
		return
	_elapsed += delta
	_tick -= delta
	queue_redraw()
	if _tick > 0.0:
		return
	_tick = tick_rate
	_damage_cone()


func _damage_cone() -> void:
	var forward := Vector2.RIGHT.rotated(global_rotation)
	var half_cone := deg_to_rad(cone_deg * 0.5)

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		var offset: Vector2 = node.global_position - global_position
		var dist := offset.length()
		if dist <= 0.0 or dist > flame_range:
			continue
		if absf(forward.angle_to(offset.normalized())) > half_cone:
			continue
		if node.has_method("take_damage"):
			node.take_damage(_damage)
			FXManager.spawn_hit_sparks(node.global_position, Color(1.0, 0.5, 0.15))

	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if not is_instance_valid(node):
			continue
		var offset: Vector2 = node.global_position - global_position
		var dist := offset.length()
		if dist <= 0.0 or dist > flame_range:
			continue
		if absf(forward.angle_to(offset.normalized())) > half_cone:
			continue
		if node.has_method("take_damage"):
			node.take_damage(_damage)
			FXManager.spawn_hit_sparks(node.global_position, Color(1.0, 0.5, 0.15))

	for node in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(node):
			continue
		var offset: Vector2 = node.global_position - global_position
		var dist := offset.length()
		if dist <= 0.0 or dist > flame_range * 0.85:
			continue
		if absf(forward.angle_to(offset.normalized())) > half_cone:
			continue
		if node.has_method("take_hit"):
			node.call_deferred("take_hit", global_position)


func _draw() -> void:
	var half := deg_to_rad(cone_deg * 0.5)
	var left := Vector2.RIGHT.rotated(-half) * flame_range
	var right := Vector2.RIGHT.rotated(half) * flame_range
	var alpha := 0.22 + sin(_elapsed * 18.0) * 0.06
	draw_colored_polygon(
		PackedVector2Array([Vector2.ZERO, left, right]),
		Color(1.0, 0.45, 0.1, alpha)
	)
