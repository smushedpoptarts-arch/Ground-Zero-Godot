extends "res://scripts/enemy_base.gd"

const SpriteFactory = preload("res://scripts/sprite_factory.gd")

@export var contact_damage: int = 10
@export var contact_range: float = 32.0
@export var contact_cooldown: float = 0.8

var _contact_timer: float = 0.0


## The hand-drawn zed: 160x151 cells, one row per animation, both facings
## drawn by hand. Never flipped - the sheet has a real left and a real right.
const ZED_SHEET := "res://assets/sprites/zombie/zed_frames.png"
const ZED_CELL := Vector2i(160, 151)
const ZED_ROWS := {
	"idle_right": {"row": 0, "frames": 4},
	"idle_left": {"row": 1, "frames": 4},
	"walk_right": {"row": 2, "frames": 6},
	"walk_left": {"row": 3, "frames": 6},
	"attack": {"row": 4, "frames": 8},
	"hit": {"row": 5, "frames": 8},
	"death": {"row": 6, "frames": 6},
}


func _setup_sprite() -> void:
	# Drawn from the pack's own folders, one animation per folder. The frames
	# arrive already trimmed and standing 62px tall, so no scale maths here.
	if not use_pack("Zombie_Villager_1"):
		use_sheet("neutral_ghoulie")
	sprite.play(&"walk")


func _get_combat_velocity(_delta: float, player: Node2D) -> Vector2:
	if player == null:
		return Vector2.ZERO
	return _ai.get_chase_velocity(
		self,
		_ai.get_combat_target(player, _detects_player),
		move_speed
	)


func _update_combat(delta: float, player: Node2D) -> void:
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	if player == null:
		_play_directional(&"idle")
		return

	if velocity.length_squared() > 100.0:
		_play_directional(&"walk")
	else:
		_play_directional(&"idle")

	if global_position.distance_to(player.global_position) <= contact_range and _contact_timer <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(get_scaled_damage(contact_damage))
			_contact_timer = contact_cooldown
			_set_animation(&"attack")


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(1.0, 0.55, 0.45))
