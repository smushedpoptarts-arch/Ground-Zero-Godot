extends Node

const SoundFactory = preload("res://scripts/sound_factory.gd")

const HIT_SPARK_SCENE := preload("res://scenes/fx/hit_spark.tscn")
const MUZZLE_FLASH_SCENE := preload("res://scenes/fx/muzzle_flash.tscn")

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _camera: Camera2D


func _ready() -> void:
	_sounds = {
		"gunshot": SoundFactory.create_gunshot(),
		"hit": SoundFactory.create_hit(),
		"enemy_death": SoundFactory.create_enemy_death(),
		"xp_pickup": SoundFactory.create_xp_pickup(),
		"player_hurt": SoundFactory.create_player_hurt(),
	}
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = &"Master"
		add_child(player)
		_players.append(player)


func bind_camera(camera: Camera2D) -> void:
	_camera = camera


func play_sound(sound_name: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(sound_name):
		return
	var stream: AudioStream = _sounds[sound_name]
	for player in _players:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume_db
			player.pitch_scale = pitch
			player.play()
			return
	_players[0].stream = stream
	_players[0].volume_db = volume_db
	_players[0].pitch_scale = pitch
	_players[0].play()


func screen_shake(strength: float, duration: float = 0.12) -> void:
	if _camera != null and _camera.has_method("shake"):
		_camera.call("shake", strength, duration)


func spawn_muzzle_flash(global_pos: Vector2, rotation_rad: float) -> void:
	var flash := MUZZLE_FLASH_SCENE.instantiate()
	_add_fx(flash, global_pos, rotation_rad)


func spawn_hit_sparks(global_pos: Vector2, color: Color = Color(1.0, 0.85, 0.35)) -> void:
	var sparks := HIT_SPARK_SCENE.instantiate()
	if sparks.has_method("setup"):
		sparks.setup(color)
	_add_fx(sparks, global_pos)


func spawn_player_hurt_fx() -> void:
	screen_shake(1.4, 0.08)
	play_sound(&"player_hurt", -10.0, randf_range(0.95, 1.05))
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("flash_damage"):
		hud.flash_damage()


func spawn_death_burst(global_pos: Vector2) -> void:
	spawn_hit_sparks(global_pos, Color(0.95, 0.35, 0.35))
	screen_shake(2.5, 0.1)


func spawn_weapon_pickup_ping(global_pos: Vector2) -> void:
	spawn_hit_sparks(global_pos, Color(0.95, 0.85, 0.35))
	play_sound(&"xp_pickup", -6.0, 0.85)


func _add_fx(node: Node2D, global_pos: Vector2, rotation_rad: float = 0.0) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var fx_layer := root.get_node_or_null("FX")
	if fx_layer == null:
		fx_layer = Node2D.new()
		fx_layer.name = "FX"
		fx_layer.z_index = 50
		root.add_child(fx_layer)
	node.global_position = global_pos
	node.global_rotation = rotation_rad
	fx_layer.add_child(node)
