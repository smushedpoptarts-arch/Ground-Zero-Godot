extends SceneTree

## Boots the real menu scene and presses SURVIVAL the way a click does.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	print("STEP load menu")
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	print("STEP press survival button")
	var btn = menu.get_node("MainMenu/MenuButtons/SurvivalButton")
	btn.pressed.emit()
	for i in 60:
		await process_frame
	print("STEP after 60 frames, current_scene=", current_scene.scene_file_path if current_scene else "none")
	var s := get_first_node_in_group("survival_mode")
	print("STEP survival=", s, " running=", s.running if s else "n/a")
	for i in 180:
		await process_frame
	print("STEP elapsed=", s.elapsed if s else "n/a", " alive=", s._spawned.size() if s else "n/a", " kills=", s.kills if s else "n/a")
	print("DONE")
	quit(0)
