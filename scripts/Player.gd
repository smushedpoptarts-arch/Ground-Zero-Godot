extends CharacterBody2D

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var base_move_speed: float = 200.0
@export var aim_deadzone: float = 0.2

@onready var health: Node = $Health
@onready var player_xp: Node = $PlayerXP
@onready var player_stats: Node = $PlayerStats
@onready var player_weapon: Node = $PlayerWeapon
@onready var body_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var muzzle: Marker2D = $WeaponPivot/Muzzle

var _base_modulate: Color


func _ready() -> void:
	add_to_group("player")
	body_sprite.sprite_frames = SpriteFactory.create_survivalist_frames()
	body_sprite.play(&"idle")
	player_weapon.setup(self, weapon_sprite, muzzle, weapon_pivot, player_stats)
	_base_modulate = body_sprite.modulate
	health.damaged.connect(_on_damaged)
	call_deferred("_bind_fx_camera")


func _bind_fx_camera() -> void:
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		FXManager.bind_camera(camera)


func _physics_process(delta: float) -> void:
	if not health.is_alive():
		player_weapon.update_weapon(delta, false)
		return

	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * player_stats.get_move_speed(base_move_speed)
	move_and_slide()

	if velocity.length_squared() > 0.0:
		if body_sprite.animation != &"walk":
			body_sprite.play(&"walk")
	else:
		if body_sprite.animation != &"idle":
			body_sprite.play(&"idle")

	var aim_input := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if aim_input.length() > aim_deadzone:
		weapon_pivot.rotation = aim_input.angle()
		weapon_pivot.z_index = -1 if aim_input.y > 0.2 else 1

	player_weapon.update_weapon(delta, Input.is_action_pressed("fire"))


func take_damage(amount: int) -> void:
	health.take_damage(amount)


func _on_damaged(_amount: int, _remaining: int) -> void:
	body_sprite.modulate = Color(1.3, 0.6, 0.6)
	get_tree().create_timer(0.12).timeout.connect(_reset_body_modulate)
	FXManager.spawn_player_hurt_fx()


func _reset_body_modulate() -> void:
	if is_instance_valid(body_sprite):
		body_sprite.modulate = _base_modulate
