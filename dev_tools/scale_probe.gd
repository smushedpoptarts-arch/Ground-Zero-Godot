extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(3.0).timeout
	var player = get_first_node_in_group("player")
	var pbs = player.get_node("AnimatedSprite2D")
	print("PLAYER tex=", pbs.sprite_frames.get_frame_texture(pbs.animation, 0).get_size(),
		" sprite_scale=", pbs.scale, " root_scale=", player.scale,
		" on_screen_h=", pbs.sprite_frames.get_frame_texture(pbs.animation,0).get_size().y * pbs.scale.y * player.scale.y)
	var seen := 0
	for e in get_nodes_in_group("enemies"):
		if seen >= 4: break
		var s = e.get_node_or_null("AnimatedSprite2D")
		if s == null or s.sprite_frames == null: continue
		var t = s.sprite_frames.get_frame_texture(s.animation, 0)
		print(e.name, " tex=", t.get_size(), " sprite_scale=", s.scale,
			" root_scale=", e.scale,
			" on_screen_h=", t.get_size().y * s.scale.y * e.scale.y)
		seen += 1
	quit()
