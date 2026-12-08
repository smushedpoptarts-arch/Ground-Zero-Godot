extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 90: await process_frame
	var p = get_first_node_in_group("player")
	if p == null:
		print("NO PLAYER"); quit(); return
	var s = p.get_node_or_null("AnimatedSprite2D")
	print("sprite node=", s != null)
	if s == null: quit(); return
	print("animation=", s.animation, " frames=", s.sprite_frames.get_frame_count(s.animation) if s.sprite_frames else -1)
	print("animations=", s.sprite_frames.get_animation_names() if s.sprite_frames else [])
	var t = s.sprite_frames.get_frame_texture(s.animation, 0) if s.sprite_frames else null
	print("tex=", t.get_size() if t else "NULL")
	print("scale=", s.scale, " offset=", s.offset)
	# Does the cyber folder resolve at all?
	print("cyber dir exists=", DirAccess.dir_exists_absolute("res://assets/player/cyber/cyber_marksman_v1/cyber_marksmen_v1_512x512_Godot"))
	print("cyber Idle/E files=", DirAccess.get_files_at("res://assets/player/cyber/cyber_marksman_v1/cyber_marksmen_v1_512x512_Godot/Idle/E").size())
	quit()
