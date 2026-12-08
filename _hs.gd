extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	for i in 120:
		await process_frame

	var fx = root.get_node_or_null("FXManager")
	print("FXManager: ", fx != null)
	if fx == null: quit(); return

	# THE SCENARIO: a hit_stop is running, THEN the level-up pause happens
	print("--- starting hit_stop, then pausing mid-hit-stop ---")
	fx.hit_stop(0.5)                 # long stop so we can pause inside it
	await process_frame
	print("time_scale right after hit_stop: ", Engine.time_scale)

	paused = true
	print("paused. time_scale: ", Engine.time_scale)
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 1_000_000:
		await process_frame
	print("after 1s paused. time_scale: ", Engine.time_scale, "  _hit_stop_active: ", fx._hit_stop_active)

	paused = false
	print("unpaused. time_scale: ", Engine.time_scale)
	for i in 5:
		await process_frame
		print("  frame %d: time_scale=%.3f" % [i, Engine.time_scale])
	quit()
