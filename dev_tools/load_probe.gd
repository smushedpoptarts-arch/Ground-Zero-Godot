extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	print("--- SURVIVAL LOAD ---")
	root.get_node("GameMode").mode = 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 240: await process_frame
	var p = get_first_node_in_group("player")
	print("player=", p != null)
	if p != null:
		var w = p.get_parent()
		var s = w.get_node_or_null("SurvivalMode")
		print("survival=", s != null)
		if s != null:
			print("running=", s.running, " wave=", s.wave, " elapsed=", int(s.elapsed), " kills=", s.kills, " alive=", s.alive_count())
	print("DONE")
	quit()
