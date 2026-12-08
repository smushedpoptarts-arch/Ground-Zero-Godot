extends SceneTree
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var b = load("res://scenes/enemies/brute_enemy.tscn").instantiate()
	root.add_child(b)
	await process_frame
	await process_frame
	await process_frame
	print("root scale: ", b.scale)
	for c in b.get_children():
		print("  child: ", c.name, " (", c.get_class(), ")", " scale=", c.scale if c is Node2D else "-")
		if c is AnimatedSprite2D and c.sprite_frames:
			var a = c.sprite_frames.get_animation_names()
			if a.size() > 0:
				var t = c.sprite_frames.get_frame_texture(a[0], 0)
				if t: print("     frame: ", t.get_size(), "  on-screen: ", t.get_size() * c.scale * b.scale)
		if c is CollisionShape2D: print("     shape: ", c.shape, " radius=", c.shape.radius if c.shape is CircleShape2D else "-")
	b.free()
	quit()
