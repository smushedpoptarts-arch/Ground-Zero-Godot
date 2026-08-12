extends Node

signal weapon_changed(weapon_name: String)

enum Type { RIFLE, SHOTGUN, ROCKET, FLAMETHROWER }

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

const WEAPON_NAMES := {
	Type.RIFLE: "Assault Rifle",
	Type.SHOTGUN: "Shotgun",
	Type.ROCKET: "Rocket Launcher",
	Type.FLAMETHROWER: "Flamethrower",
}

const FIRE_RATES := {
	Type.RIFLE: 0.15,
	Type.SHOTGUN: 0.72,
	Type.ROCKET: 1.15,
	Type.FLAMETHROWER: 0.08,
}

const BASE_DAMAGE := {
	Type.RIFLE: 1,
	Type.SHOTGUN: 1,
	Type.ROCKET: 4,
	Type.FLAMETHROWER: 1,
}

@export var bullet_scene: PackedScene
@export var rocket_scene: PackedScene
@export var flame_jet_scene: PackedScene

var current_type: Type = Type.RIFLE
var _cooldown: float = 0.0
var _flame_jet: Node2D
var _weapon_sprite: Sprite2D
var _muzzle: Marker2D
var _pivot: Node2D
var _player: CharacterBody2D
var _stats: Node


func setup(
	player: CharacterBody2D,
	weapon_sprite: Sprite2D,
	muzzle: Marker2D,
	pivot: Node2D,
	stats: Node
) -> void:
	_player = player
	_weapon_sprite = weapon_sprite
	_muzzle = muzzle
	_pivot = pivot
	_stats = stats
	_apply_visual(Type.RIFLE)


func update_weapon(delta: float, fire_pressed: bool) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

	if current_type == Type.FLAMETHROWER:
		_update_flamethrower(delta, fire_pressed)
		return

	if not fire_pressed or _cooldown > 0.0:
		return

	var rate: float = FIRE_RATES[current_type]
	if _stats != null:
		rate /= _stats.get_fire_rate_multiplier()
	_cooldown = rate

	match current_type:
		Type.RIFLE:
			_fire_bullet(0.0, 600.0, _get_damage(Type.RIFLE), 2.0)
		Type.SHOTGUN:
			_fire_shotgun()
		Type.ROCKET:
			_fire_rocket()
	_fire_fx()


func equip(weapon_type: Type) -> void:
	if current_type == Type.FLAMETHROWER:
		_stop_flame()
	current_type = weapon_type
	_cooldown = 0.2
	_apply_visual(weapon_type)
	weapon_changed.emit(WEAPON_NAMES[weapon_type])


func get_weapon_name() -> String:
	return WEAPON_NAMES[current_type]


func _get_damage(weapon_type: Type) -> int:
	var base: int = BASE_DAMAGE[weapon_type]
	if _stats != null:
		return _stats.get_damage(base)
	return base


func _fire_shotgun() -> void:
	var spread := 0.38
	var pellets := 6
	for i in pellets:
		var angle := _pivot.global_rotation + randf_range(-spread, spread)
		_fire_bullet(angle, 420.0, _get_damage(Type.SHOTGUN), 0.55)
	FXManager.play_sound(&"gunshot", -4.0, 0.75)
	FXManager.screen_shake(2.5, 0.1)


func _fire_rocket() -> void:
	if rocket_scene == null:
		return
	var rocket := rocket_scene.instantiate() as Node2D
	rocket.global_position = _muzzle.global_position
	rocket.global_rotation = _pivot.global_rotation
	if rocket.has_method("set_damage"):
		rocket.set_damage(_get_damage(Type.ROCKET))
	_add_projectile(rocket)
	FXManager.play_sound(&"gunshot", -2.0, 0.55)
	FXManager.screen_shake(4.0, 0.14)


func _fire_bullet(
	angle_offset: float,
	speed: float,
	damage: int,
	lifetime: float
) -> void:
	if bullet_scene == null:
		return
	var bullet := bullet_scene.instantiate() as Node2D
	bullet.global_position = _muzzle.global_position
	bullet.global_rotation = _pivot.global_rotation + angle_offset
	if bullet.has_method("configure"):
		bullet.configure(speed, damage, lifetime)
	_add_projectile(bullet)


func _update_flamethrower(_delta: float, fire_pressed: bool) -> void:
	if not fire_pressed:
		_stop_flame()
		return

	if _flame_jet == null and flame_jet_scene != null:
		_flame_jet = flame_jet_scene.instantiate()
		_add_projectile(_flame_jet)
		_fire_fx()

	if _flame_jet != null and is_instance_valid(_flame_jet):
		_flame_jet.global_position = _muzzle.global_position
		_flame_jet.global_rotation = _pivot.global_rotation
		if _flame_jet.has_method("set_damage"):
			_flame_jet.set_damage(_get_damage(Type.FLAMETHROWER))


func _stop_flame() -> void:
	if _flame_jet != null and is_instance_valid(_flame_jet):
		_flame_jet.queue_free()
	_flame_jet = null


func _add_projectile(node: Node2D) -> void:
	var bullets := _player.get_parent().get_node_or_null("Bullets")
	if bullets:
		bullets.add_child(node)
	else:
		_player.get_tree().current_scene.add_child(node)


func _fire_fx() -> void:
	FXManager.spawn_muzzle_flash(_muzzle.global_position, _pivot.global_rotation)
	if current_type != Type.SHOTGUN:
		FXManager.play_sound(&"gunshot", -6.0, randf_range(0.92, 1.05))
		FXManager.screen_shake(1.2, 0.07)


func _apply_visual(weapon_type: Type) -> void:
	match weapon_type:
		Type.RIFLE:
			SpriteFactory.setup_rifle(_weapon_sprite, _muzzle, _pivot)
		Type.SHOTGUN:
			SpriteFactory.setup_shotgun(_weapon_sprite, _muzzle, _pivot)
		Type.ROCKET:
			SpriteFactory.setup_rocket_launcher(_weapon_sprite, _muzzle, _pivot)
		Type.FLAMETHROWER:
			SpriteFactory.setup_flamethrower(_weapon_sprite, _muzzle, _pivot)
