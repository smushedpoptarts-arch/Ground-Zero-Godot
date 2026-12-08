extends SceneTree

## The menu path, without the menu: does the run scene itself come up in
## survival mode? Prints a line at each step so a hang shows where it stopped.
##
## Run:  Godot --headless --path . --script res://dev_tools/survival_scene.gd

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
	print("STEP setting survival mode")
	root.get_node("GameMode").mode = 1
	print("STEP loading main.tscn")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	print("STEP scene added")

	var last := -1
	for i in 240:
		await process_frame
		var s := get_first_node_in_group("survival_mode")
		var n: int = s._spawned.size() if s != null else -1
		if n != last and i % 10 == 0:
			print("frame ", i, " spawned=", n)
			last = n

	var s := get_first_node_in_group("survival_mode")
	var player = get_first_node_in_group("player")
	var hud = get_first_node_in_group("hud")
	_check("survival node exists", s != null)
	_check("player exists", player != null)
	_check("hud exists", hud != null)
	if s != null and player != null and hud != null:
		_check("run is running", s.running)
		_check("hud in survival layout", hud._survival)
		_check("hud bound", s.boss_arrived.get_connections().size() > 0,
			"boss=%d" % s.boss_arrived.get_connections().size())
		_check("enemies spawned", s._spawned.size() > 0, "alive=%d kills=%d" % [s._spawned.size(), s.kills])
		_check("player alive", player.is_alive() if player.has_method("is_alive") else true)
	print("----")
	print("FAILURES: ", _fail)
	quit(1 if _fail > 0 else 0)
