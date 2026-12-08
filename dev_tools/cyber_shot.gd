extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	var p = get_first_node_in_group("player")
	print("player=", p != null)
	if p:
		var bs = p.get_node("AnimatedSprite2D")
		print("frames null=", bs.sprite_frames == null,
			" anim=", bs.animation,
			" scale=", bs.scale,
			" animcount=", bs.sprite_frames.get_animation_names().size() if bs.sprite_frames else -1)
	await create_timer(1.0).timeout
	var img = root.get_texture().get_image()
	img.save_png("res://dev_tools/shot/cyber_live.png")
	print("saved")
	quit()
