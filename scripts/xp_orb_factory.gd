extends RefCounted

const XP_ORB_SCENE := preload("res://scenes/xp_orb.tscn")


static func create_orb_texture() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(8, 8)
	for y in 16:
		for x in 16:
			var dist := Vector2(x, y).distance_to(center) / 8.0
			if dist <= 1.0:
				var alpha := pow(1.0 - dist, 1.4)
				var core := Color(0.95, 1.0, 0.55, alpha)
				if dist < 0.35:
					core = Color(1.0, 1.0, 0.85, alpha)
				img.set_pixel(x, y, core)
	return ImageTexture.create_from_image(img)


static func spawn_orb(parent: Node, global_pos: Vector2, amount: int) -> void:
	var orb := XP_ORB_SCENE.instantiate()
	if orb.has_method("set_xp"):
		orb.set_xp(amount)

	var pickups := parent.get_node_or_null("Pickups")
	if pickups == null:
		pickups = Node2D.new()
		pickups.name = "Pickups"
		pickups.z_index = 10
		parent.add_child(pickups)

	var spawn_pos := global_pos + Vector2(randf_range(-8, 8), randf_range(-8, 8))
	pickups.call_deferred("add_child", orb)
	orb.call_deferred("set_global_position", spawn_pos)
