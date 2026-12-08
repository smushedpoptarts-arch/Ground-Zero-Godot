extends Area2D

const OrbFactory = preload("res://scripts/xp_orb_factory.gd")

@export var xp_amount: int = 5
@export var magnet_range: float = 72.0
@export var pickup_range: float = 14.0
@export var magnet_speed: float = 260.0

@onready var sprite: Sprite2D = $Sprite2D

var _pulse := 0.0


func _ready() -> void:
	sprite.texture = OrbFactory.create_orb_texture()
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask = 1


func set_xp(amount: int) -> void:
	xp_amount = maxi(amount, 1)


func _process(delta: float) -> void:
	_pulse += delta * 6.0
	var glow := 0.75 + sin(_pulse) * 0.25
	sprite.modulate = Color(glow, glow, glow * 0.85)
	sprite.scale = Vector2.ONE * (0.9 + sin(_pulse * 1.3) * 0.12)

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return

	var offset := player.global_position - global_position
	var dist := offset.length()
	# Pickup upgrades widen the magnet.
	var bonus := 0.0
	var stats := player.get_node_or_null("PlayerStats")
	if stats != null and stats.has_method("get_pickup_bonus"):
		bonus = stats.get_pickup_bonus()
	if dist <= pickup_range:
		_collect(player)
	elif dist <= magnet_range + bonus:
		global_position += offset.normalized() * magnet_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_collect(body)


func _collect(player: Node) -> void:
	if player.has_node("PlayerXP"):
		player.get_node("PlayerXP").add_xp(xp_amount)
	FXManager.play_sound(&"xp_pickup", -2.0, randf_range(0.95, 1.1))
	queue_free()
