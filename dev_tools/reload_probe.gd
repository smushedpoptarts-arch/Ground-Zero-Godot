extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in 120: await process_frame
	var p = get_first_node_in_group("player")
	if p == null:
		print("NO PLAYER"); quit(); return
	var w = p.get_node_or_null("PlayerWeapon")
	print("weapon node=", w != null)
	if w:
		print("gun=", w.get_weapon_name(), " mag=", w.magazine_size(), " ammo=", w.ammo_text())
		# Fire until the magazine runs dry, then check the reload starts.
		for i in 30:
			w.update_weapon(0.05, true)
			if w.rounds_left <= 0:
				break
		print("after firing: rounds=", w.rounds_left, " reloading=", w.is_reloading())
		w.update_weapon(0.05, true)
		print("trigger pulled empty -> reloading=", w.is_reloading())
		for i in 60:
			w.update_weapon(0.05, false)
			if not w.is_reloading():
				break
		print("after reload: rounds=", w.rounds_left, " reloading=", w.is_reloading())
	quit()
