extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("GameMode").mode = 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 300: await process_frame
	var p = get_first_node_in_group("player")
	var w = p.get_parent()
	var s = w.get_node_or_null("SurvivalMode")
	var hud = get_first_node_in_group("hud")
	print("running=", s.running, " wave=", s.wave, " elapsed=", int(s.elapsed), " alive=", s.alive_count())
	print("kills label: '", hud.graves_label.text, "'")
	print("bosses:", s.BOSS_TIMES)
	print("next boss:", s.next_boss_name(), " at ", s.next_boss_time())
	# Jump the clock to the first boss and let it arrive.
	s.elapsed = 179.0
	for i in 240: await process_frame
	print("boss alive=", s.boss_alive(), " panel visible=", hud._boss_panel.visible, " title='", hud._boss_name.text, "'")
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://dev_tools/shot/surv_boss.png")
	print("DONE")
	quit()
