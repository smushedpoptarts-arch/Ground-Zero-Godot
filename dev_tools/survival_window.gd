extends SceneTree

## Menu -> SURVIVAL on the real renderer, with a screenshot once the run is up.

var _scene: Node = null


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.get_node("GameMode").mode = 1
	_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(_scene)
	current_scene = _scene
	for i in 240:
		await process_frame
	var s := get_first_node_in_group("survival_mode")
	var hud = get_first_node_in_group("hud")
	print("STEP alive=", s._spawned.size() if s else "n/a", " elapsed=", s.elapsed if s else "n/a")
	print("STEP kills=", hud.graves_label.text if hud else "n/a", " tier=", hud._tier_label.text if hud and hud._tier_label else "n/a")
	print("STEP clock=", hud.timer_label.get_time_text() if hud and hud.timer_label.has_method("get_time_text") else "n/a")
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("C:/Users/Admin/Desktop/godot/GODOT_Emerald Decay Ground Zero Version 1.2/dev_tools/shot/survival_run.png")
	print("STEP saved")
	quit(0)
