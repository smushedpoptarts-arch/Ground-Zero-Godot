extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("GameMode").mode = 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 100: await process_frame
	var p = get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	var names = ["rifle", "shotgun", "rocket", "pistol"]
	var types = [0, 1, 2, 4]
	for i in 4:
		w.equip(types[i])
		for k in 6: await process_frame
		print("type=", types[i], " gun=", w._gun_name(), " tex=", w._weapon_sprite.texture.resource_path.get_file() if w._weapon_sprite.texture else "NONE")
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://dev_tools/shot/guns_ingame.png")
	print("shot saved")
	quit()
