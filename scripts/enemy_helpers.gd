extends RefCounted

const SEPARATION_RADIUS := 48.0


static func get_player(tree: SceneTree) -> Node2D:
	return tree.get_first_node_in_group("player") as Node2D


static func is_in_aggro(from: Vector2, player: Node2D, aggro_range: float) -> bool:
	return from.distance_to(player.global_position) <= aggro_range


static func apply_separation(
	enemy: CharacterBody2D,
	base_velocity: Vector2,
	delta: float,
	strength: float = 120.0
) -> Vector2:
	var separation := Vector2.ZERO
	for node in enemy.get_tree().get_nodes_in_group("enemies"):
		if node == enemy:
			continue
		var offset: Vector2 = enemy.global_position - node.global_position
		var distance: float = offset.length()
		if distance > 0.0 and distance < SEPARATION_RADIUS:
			separation += offset.normalized() * (SEPARATION_RADIUS - distance)

	return base_velocity + separation * strength * delta


static func face_direction_topdown(sprite: AnimatedSprite2D, direction: Vector2) -> void:
	if absf(direction.x) > 0.05:
		sprite.flip_h = direction.x < 0.0


## Pick the animation for the way the creature is facing.
##
## Sheets that carry a real left and right drawing (the hand-drawn ones) must
## never be flipped: mirroring a hand-painted face reads as a different
## creature. So when both `<action>_left` and `<action>_right` exist, the sprite
## is kept unflipped and the animation itself carries the direction.
## Returns the animation to play; the caller plays it.
static func directional_anim(
	sprite: AnimatedSprite2D,
	action: StringName,
	direction: Vector2,
	fallback: StringName = &"idle"
) -> StringName:
	var frames := sprite.sprite_frames
	if frames == null:
		return fallback
	var left := StringName("%s_left" % action)
	var right := StringName("%s_right" % action)
	if frames.has_animation(left) and frames.has_animation(right):
		sprite.flip_h = false
		return left if direction.x < 0.0 else right
	return action


static func flash_sprite(sprite: CanvasItem, base_modulate: Color, tree: SceneTree) -> void:
	sprite.modulate = Color(1.5, 1.5, 1.5)
	await tree.create_timer(0.08).timeout
	if is_instance_valid(sprite):
		sprite.modulate = base_modulate
