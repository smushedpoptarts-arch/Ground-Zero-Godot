extends SceneTree

var _hud: Node

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("GameMode").mode = 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 120: await process_frame
	_hud = get_first_node_in_group("hud")
	var player = get_first_node_in_group("player")
	var world = player.get_parent()
	var s = world.get_node_or_null("SurvivalMode")

	var arrivals := [0]
	s.boss_arrived.connect(func(n, c): arrivals[0] += 1)
	s.elapsed = 178.0
	for i in 200: await process_frame

	print("arrivals=", arrivals[0], " hud valid=", is_instance_valid(_hud))
	var conns = s.boss_arrived.get_connections()
	for c in conns:
		print("  -> ", c.callable, " valid=", c.callable.is_valid())
	print("hud in tree=", _hud.is_inside_tree(), " processing=", _hud.is_processing())
	print("same survival? ", s.get_instance_id(), " vs hud sees ", get_first_node_in_group("survival_mode").get_instance_id())
	_hud._on_boss_arrived("MANUAL", Color.RED)
	print("after manual: visible=", _hud._boss_panel.visible)
	_hud._boss_panel.visible = false
	print("set false again: ", _hud._boss_panel.visible)
	print("boss alive=", s.boss_alive(), " next=", s.next_boss_name())
	print("bar visible=", _hud._boss_panel.visible, " name='", _hud._boss_name.text, "'")
	var pool0 = s._boss.get_node_or_null("Health")
	print("pool found=", pool0 != null, " cur=", pool0.current_health if pool0 else -1, " max=", pool0.max_health if pool0 else -1)
	print("check A: survival=", get_first_node_in_group("survival_mode"))
	print("check B: panel=", _hud._boss_panel)
	_hud._tick_boss_bar()
	_hud._boss_panel.visible = true
	print("check D: set true -> ", _hud._boss_panel.visible)
	var su = get_first_node_in_group("survival_mode")
	print("check E: su._boss=", su._boss, " valid=", is_instance_valid(su._boss) if su._boss else false)
	_hud._boss_panel.visible = true
	print("after set: ", _hud._boss_panel.visible, " in tree=", _hud._boss_panel.is_inside_tree())
	_hud._tick_survival_clock()
	print("clock label now: ", _hud.timer_label.get_time_text() if _hud.timer_label.has_method("get_time_text") else _hud.graves_label.text)
	_hud._tick_boss_bar()
	print("after manual tick visible=", _hud._boss_panel.visible)
	print("boss_alive()=", s.boss_alive(), " _boss=", s._boss)
	print("hud's own check: ", s._boss != null and is_instance_valid(s._boss))
	var boss = s._boss
	if boss != null:
		var pool = boss.get_node("Health")
		boss._materialising = false
		pool.take_damage(1000)
		print("boss ", boss.boss_name, " hp=", pool.max_health, " after 1000 raw -> ", pool.current_health)
		await create_timer(0.4).timeout
		print("bar width now=", _hud._boss_fill.scale.x)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://dev_tools/shot/boss.png")
	quit()
