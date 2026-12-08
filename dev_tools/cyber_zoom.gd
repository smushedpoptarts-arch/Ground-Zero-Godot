extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(2.0).timeout
	var p = get_first_node_in_group("player")
	p.set_physics_process(false)
	var cam = p.get_node_or_null("Camera2D")
	if cam: cam.zoom = Vector2(2.4, 2.4)
	var bs = p.get_node("AnimatedSprite2D")
	bs.play(&"idle_s"); bs.pause(); bs.frame = 0
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://dev_tools/shot/cyber_close.png")
	print("saved")
	quit()
