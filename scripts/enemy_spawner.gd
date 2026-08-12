extends StaticBody2D

const SpriteFactory = preload("res://scripts/sprite_factory.gd")
const HealthScript = preload("res://scripts/health.gd")

@export var enemy_scene: PackedScene
@export var source_enemy_hp: int = 3
@export var grave_style: String = "regular"
@export var spawn_interval: float = 4.0
@export var max_alive: int = 4
@export var initial_delay: float = 1.0
@export var spawn_radius: float = 100.0
@export var min_player_distance: float = 240.0
@export var guard_radius: float = 170.0

@onready var health: Node = $Health
@onready var sprite: Sprite2D = $Sprite2D

var _timer: float = 0.0
var _spawned: Array[Node] = []
var _base_spawn_interval: float = 0.0
var _base_max_alive: int = 0
var _base_hp: int = 0
var _alive: bool = true
var _base_modulate: Color = Color.WHITE


func _ready() -> void:
	add_to_group("enemy_spawners")
	collision_layer = 16
	collision_mask = 0

	_base_spawn_interval = spawn_interval
	_base_max_alive = max_alive
	_base_hp = source_enemy_hp * 4
	health.max_health = _base_hp
	health.current_health = _base_hp
	_apply_difficulty_health()

	sprite.texture = SpriteFactory.create_grave_texture(grave_style)
	sprite.centered = true
	sprite.offset = Vector2(0, -4)
	_base_modulate = sprite.modulate
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_timer = initial_delay
	queue_redraw()


func _process(delta: float) -> void:
	if not _alive:
		return

	_cleanup_spawned()
	_timer -= delta
	if _timer > 0.0:
		return

	_timer = _get_spawn_interval()
	if _spawned.size() >= _get_max_alive() or enemy_scene == null:
		return

	var enemy := enemy_scene.instantiate()
	enemy.global_position = _pick_spawn_position()

	var enemies := get_tree().current_scene.get_node_or_null("Enemies")
	if enemies:
		enemies.add_child(enemy)
	else:
		get_tree().current_scene.add_child(enemy)

	if enemy.has_method("apply_difficulty"):
		enemy.apply_difficulty(DifficultyManager.get_level())
	if enemy.has_method("assign_home_spawner"):
		enemy.assign_home_spawner(self)

	_spawned.append(enemy)


func take_damage(amount: int) -> void:
	if not _alive:
		return
	health.take_damage(amount)


func get_guard_radius() -> float:
	return guard_radius


func is_operational() -> bool:
	return _alive


func _apply_difficulty_health() -> void:
	var scaled := maxi(int(round(_base_hp * DifficultyManager.health_multiplier())), 1)
	health.max_health = scaled
	health.current_health = scaled


func _get_spawn_interval() -> float:
	return _base_spawn_interval * DifficultyManager.spawn_interval_multiplier()


func _get_max_alive() -> int:
	return _base_max_alive + DifficultyManager.max_alive_bonus()


func _pick_spawn_position() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	for _attempt in 16:
		var offset := Vector2.from_angle(randf() * TAU) * randf_range(spawn_radius * 0.25, spawn_radius)
		var candidate := global_position + offset
		if player == null or candidate.distance_to(player.global_position) >= min_player_distance:
			if _is_far_from_other_enemies(candidate, 56.0):
				return candidate

	return global_position + Vector2.from_angle(randf() * TAU) * spawn_radius * 0.6


func _is_far_from_other_enemies(pos: Vector2, min_dist: float) -> bool:
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(pos) < min_dist:
			return false
	return true


func _cleanup_spawned() -> void:
	for i in range(_spawned.size() - 1, -1, -1):
		if not is_instance_valid(_spawned[i]):
			_spawned.remove_at(i)


func _on_damaged(_amount: int, _remaining: int) -> void:
	sprite.modulate = Color(1.4, 1.2, 1.2)
	get_tree().create_timer(0.1).timeout.connect(_reset_modulate)
	FXManager.spawn_hit_sparks(global_position, Color(0.75, 0.75, 0.8))
	_alert_guardians()
	queue_redraw()


func _reset_modulate() -> void:
	if is_instance_valid(sprite):
		sprite.modulate = _base_modulate


func _on_died() -> void:
	_alive = false
	FXManager.spawn_death_burst(global_position)
	FXManager.play_sound(&"enemy_death", -4.0, 0.75)
	queue_free()


func _alert_guardians() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var player_pos := player.global_position if player != null else global_position
	for enemy in _spawned:
		if is_instance_valid(enemy) and enemy.has_method("alert_to_defend"):
			enemy.alert_to_defend(player_pos)


func _draw() -> void:
	if not _alive or health.max_health <= 0:
		return
	var ratio := float(health.current_health) / float(health.max_health)
	var bar_w := 28.0
	var bar_h := 4.0
	var origin := Vector2(-bar_w * 0.5, -28.0)
	draw_rect(Rect2(origin.x - 1, origin.y - 1, bar_w + 2, bar_h + 2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(origin.x, origin.y, bar_w, bar_h), Color(0.15, 0.15, 0.15, 0.9))
	draw_rect(Rect2(origin.x, origin.y, bar_w * ratio, bar_h), Color(0.55, 0.2, 0.2))
