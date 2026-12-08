extends SceneTree

## Boots the game the way the player does — main menu, then the SURVIVAL
## button — and reports whether the survival run actually comes up.
##
## Run:  Godot --headless --path . --script res://dev_tools/survival_boot.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("PASS  ", label, "  ", detail)
	else:
		_fail += 1
		print("FAIL  ", label, "  ", detail)


func _run() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 30:
		await process_frame
	_check("main menu loaded", menu.is_inside_tree())

	menu._on_survival_pressed()
	for i in 120:
		await process_frame

	var scene := current_scene
	_check("run scene loaded", scene != null and String(scene.scene_file_path).ends_with("main.tscn"),
		String(scene.scene_file_path) if scene != null else "none")
	_check("GameMode is survival", root.get_node("GameMode").is_survival())

	var s := get_first_node_in_group("survival_mode")
	_check("survival node exists", s != null)
	var player = get_first_node_in_group("player")
	_check("player exists", player != null)
	var hud = get_first_node_in_group("hud")
	_check("hud exists", hud != null)

	if s != null and player != null and hud != null:
		_check("run is running", s.running)
		_check("hud is in survival layout", hud._survival)
		_check("hud bound to the survival node",
			s.boss_arrived.get_connections().size() > 0 and s.tier_started.get_connections().size() > 0,
			"boss=%d tier=%d" % [s.boss_arrived.get_connections().size(), s.tier_started.get_connections().size()])
		_check("hud shows KILLS", hud.graves_label.text.begins_with("KILLS"), hud.graves_label.text)
		_check("hud shows a tier", hud._tier_label != null and hud._tier_label.text.begins_with("TIER"),
			hud._tier_label.text if hud._tier_label != null else "none")

		# Let a few seconds of spawning run, then check the world is alive.
		var spawn_before: int = s._spawned.size()
		for i in 300:
			await process_frame
		_check("enemies are spawning", s._spawned.size() > spawn_before or s.kills > 0,
			"alive=%d kills=%d" % [s._spawned.size(), s.kills])
		_check("player still alive", player.is_alive() if player.has_method("is_alive") else true)
		_check("clock is ticking", s.elapsed > 0.0, "%.1fs" % s.elapsed)
		_check("no objectives built", hud._obj_panel == null)
		_check("no between-levels card", hud._between_levels == null)

	print("----")
	print("FAILURES: ", _fail)
	quit(1 if _fail > 0 else 0)
