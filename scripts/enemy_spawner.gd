extends StaticBody2D

const SpriteFactory = preload("res://scripts/sprite_factory.gd")
const SheetAnim = preload("res://scripts/sheet_anim.gd")
const HealthScript = preload("res://scripts/health.gd")

@export var enemy_scene: PackedScene
@export var source_enemy_hp: int = 30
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
## True while a living gravestone guardian stands over this grave. A shielded
## grave cannot be broken: you have to kill the guardian first.
var _guardian_shield: bool = false

## Sprite sheet for the grave itself. Empty = the drawn gravestone.
@export var grave_sheet: String = "neutral_tombstone"

## A roster creature's own sheet, handed down from the spawner layout. Empty
## means "whatever this enemy type draws by default", which is what levels 1-5
## use, so their boards look exactly as they did.
@export var enemy_sheet: String = ""
## Tint laid over that sheet.
@export var enemy_tint: Color = Color.WHITE

var _anim: AnimatedSprite2D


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

	# A real sheet for the grave, if one is named. Falls back to the drawn
	# gravestone when it is not, so nothing breaks if a sheet is missing.
	var frames := SheetAnim.frames_from_sheet("res://spritesheets/units/%s.png" % grave_sheet, 5.0)
	if frames != null:
		_anim = AnimatedSprite2D.new()
		_anim.sprite_frames = frames
		_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_anim.centered = true
		# The tombstone art sits low in its cell; lift it onto the mound.
		_anim.offset = Vector2(0, -12)
		_anim.z_index = 1
		add_child(_anim)
		_anim.play(&"idle")
		sprite.visible = false
	else:
		sprite.texture = SpriteFactory.create_grave_texture(grave_style)
		sprite.centered = true
		sprite.offset = Vector2(0, -4)
	_base_modulate = sprite.modulate
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_timer = initial_delay
	queue_redraw()


func _process(delta: float) -> void:
	if _warn_cooldown > 0.0:
		_warn_cooldown -= delta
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

	# A roster creature: hand it its own art before it enters the tree.
	if enemy_sheet != "" and "override_sheet" in enemy:
		enemy.override_sheet = enemy_sheet
		enemy.override_tint = enemy_tint

	if enemy.has_method("apply_difficulty"):
		enemy.apply_difficulty(DifficultyManager.get_level())
	if enemy.has_method("assign_home_spawner"):
		enemy.assign_home_spawner(self)

	_spawned.append(enemy)


## Called by gravestone_guardian.gd: while a guardian is alive its grave is
## untouchable, so the fight is "kill the guardian, then the grave".
func set_guardian_shield(on: bool) -> void:
	if _guardian_shield == on:
		return
	_guardian_shield = on
	queue_redraw()


func is_shielded() -> bool:
	if not _alive or not _guardian_shield:
		return false
	# The flag is only ever a copy of the guardian's state. If the guardian that
	# raised it is gone, the grave is free - whatever the flag still says.
	return _has_living_guardian()


## True while any guardian in the scene is still pointing at this grave.
func _has_living_guardian() -> bool:
	for node in get_tree().get_nodes_in_group("gravestone_guardians"):
		if not is_instance_valid(node):
			continue
		if node.get("shielded_grave") == self:
			return true
	return false


func take_damage(amount: int) -> void:
	if not _alive:
		return
	if is_shielded():
		# Bullets bounce off. Show it loudly, and say WHY in words, so nobody
		# spends a minute shooting a grave wondering if the game is broken.
		FXManager.spawn_hit_sparks(global_position, Color(0.5, 0.9, 1.0))
		FXManager.spawn_burst(global_position, "impact", 0.6)
		_show_shield_warning()
		return
	health.take_damage(amount)
	FXManager.spawn_damage_number(global_position + Vector2(0.0, -34.0), amount, true)


## "SHIELDED" over a guarded grave, throttled so a held trigger does not spam it.
var _warn_cooldown: float = 0.0

func _show_shield_warning() -> void:
	if _warn_cooldown > 0.0:
		return
	_warn_cooldown = 1.2
	var label := Label.new()
	label.text = "SHIELDED - kill its guardian"
	label.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0))
	label.add_theme_font_size_override("font_size", 12)
	label.z_index = 60
	var scene := get_tree().current_scene
	if scene == null:
		return
	var fx_layer := scene.get_node_or_null("FX")
	if fx_layer == null:
		fx_layer = scene
	fx_layer.add_child(label)
	label.global_position = global_position + Vector2(-70.0, -56.0)
	var tween := label.create_tween()
	tween.tween_property(label, "global_position:y", label.global_position.y - 18.0, 0.8)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.8)
	tween.tween_callback(label.queue_free)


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
	# Only a destroyed gravestone counts. The level wipe frees the board, and
	# that must not finish a "destroy all gravestones" objective on its own.
	if health.is_alive():
		return
	_alive = false
	# Tell the objective tracker a graveyard is down. Objectives are side
	# missions now, so this pays bonus XP and nothing more.
	var objectives := get_tree().get_first_node_in_group("objectives")
	if objectives != null and objectives.has_method("notify_grave_destroyed"):
		objectives.notify_grave_destroyed()
	# Breaking a graveyard should be the biggest thing on screen: it is the whole
	# point of the level. Obliterate is the set piece, layered so it has weight.
	FXManager.spawn_burst(global_position, "obliterate", 1.5)
	FXManager.spawn_burst(global_position, "fire_large", 2.0)
	FXManager.spawn_burst(global_position, "boneswarm", 1.3)
	FXManager.spawn_burst(global_position, "bloodground", 1.4)
	FXManager.spawn_burst(global_position, "dust", 1.5)
	FXManager.spawn_hit_sparks(global_position, Color(0.85, 0.8, 0.95))
	FXManager.play_sound(&"enemy_death", -4.0, 0.75)
	FXManager.screen_shake(7.5, 0.32)

	# Every grave on the board down = the level is over. This is the ONLY thing
	# that finishes a level; no objective has a say in it.
	var last_grave: bool = not _another_grave_stands()

	# The grave has to actually leave: while this node stays in the
	# "enemy_spawners" group the mission timer keeps counting it as a live
	# graveyard, and the next level can never be cleared.
	queue_free()

	if last_grave:
		var levels := get_tree().get_first_node_in_group("level_manager")
		if levels != null and levels.has_method("notify_level_cleared"):
			levels.notify_level_cleared()


## True while any other graveyard on this board is still standing.
func _another_grave_stands() -> bool:
	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if node == self or not is_instance_valid(node):
			continue
		if node.get("_alive") == true:
			return true
	return false


func _alert_guardians() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var player_pos := player.global_position if player != null else global_position
	for enemy in _spawned:
		if is_instance_valid(enemy) and enemy.has_method("alert_to_defend"):
			enemy.alert_to_defend(player_pos)


func _draw() -> void:
	if not _alive or health.max_health <= 0:
		return
	if _guardian_shield:
		# A shielded grave is drawn with a pale ring so it reads as untouchable.
		draw_arc(Vector2(0, -4), 30.0, 0.0, TAU, 24, Color(0.45, 0.9, 1.0, 0.55), 2.0)
	var ratio := float(health.current_health) / float(health.max_health)
	var bar_w := 28.0
	var bar_h := 4.0
	var origin := Vector2(-bar_w * 0.5, -28.0)
	draw_rect(Rect2(origin.x - 1, origin.y - 1, bar_w + 2, bar_h + 2), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(origin.x, origin.y, bar_w, bar_h), Color(0.15, 0.15, 0.15, 0.9))
	draw_rect(Rect2(origin.x, origin.y, bar_w * ratio, bar_h), Color(0.55, 0.2, 0.2))
