extends Area2D

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")
const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var weapon_type: PlayerWeaponScript.Type = PlayerWeaponScript.Type.SHOTGUN
@export var magnet_range: float = 80.0
@export var pickup_range: float = 22.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label

var _pulse := 0.0
var _bob := 0.0


func _ready() -> void:
	# Never leave a pickup lying around for a weapon the player already has.
	var owner_player := get_tree().get_first_node_in_group("player")
	if owner_player != null and owner_player.has_node("PlayerWeapon"):
		var w := owner_player.get_node("PlayerWeapon")
		if w.has_method("owns") and w.owns(weapon_type):
			call_deferred("queue_free")
			return
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask = 1
	z_index = 20
	sprite.texture = SpriteFactory.create_weapon_pickup_texture(weapon_type)
	sprite.scale = Vector2(2.2, 2.2)
	label.text = PlayerWeaponScript.WEAPON_NAMES[weapon_type]


func _process(delta: float) -> void:
	_pulse += delta * 4.5
	_bob += delta * 2.2
	var glow := 0.85 + sin(_pulse) * 0.15
	sprite.modulate = Color(glow, glow * 0.92, glow * 0.55)
	sprite.scale = Vector2(2.2, 2.2) * (1.0 + sin(_pulse * 1.1) * 0.1)
	sprite.position.y = sin(_bob) * 4.0
	queue_redraw()

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var offset := player.global_position - global_position
	var dist := offset.length()
	if dist <= pickup_range:
		_collect(player)
	elif dist <= magnet_range:
		global_position += offset.normalized() * 200.0 * delta


func _draw() -> void:
	var ring_alpha := 0.25 + sin(_pulse) * 0.12
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.35, ring_alpha), 2.5)
	draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 32, Color(1.0, 0.75, 0.2, ring_alpha * 0.5), 1.5)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect(body)


func _collect(player: Node) -> void:
	if player.has_node("PlayerWeapon"):
		player.get_node("PlayerWeapon").equip(weapon_type)
	FXManager.play_sound(&"xp_pickup", 0.0, 1.2)
	queue_free()
