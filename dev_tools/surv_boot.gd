extends SceneTree

## Reproduces the real path: the menu, the SURVIVAL button press, the scene
## change, then survival. Nothing is faked.

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 60: await process_frame
	print("menu loaded")
	var btn = menu.get_node_or_null("MainMenu/MenuButtons/SurvivalButton")
	print("survival button found=", btn != null)
	if btn == null:
		print("ABORT: no button"); quit(); return
	btn.emit_signal("pressed")
	for i in 30: await process_frame
	print("GameMode.mode after press =", root.get_node("GameMode").mode)
	for i in 240: await process_frame
	var p = get_first_node_in_group("player")
	print("player=", p != null)
	if p != null:
		var s = p.get_parent().get_node_or_null("SurvivalMode")
		print("survival node=", s != null)
		if s != null:
			print("running=", s.running, " wave=", s.wave, " alive=", s.alive_count())
	print("DONE")
	quit()
