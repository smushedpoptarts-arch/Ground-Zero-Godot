extends SceneTree

var _tick_log := []
var _last_usec := 0

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	for i in 120:
		await process_frame

	physics_frame.connect(func() -> void:
		var now := Time.get_ticks_usec()
		_tick_log.append([now, paused])
	)

	Input.action_press("move_right")
	for i in 4:
		await physics_frame

	print("--- pause 1.5s, recording every physics tick and whether the tree was paused ---")
	_tick_log.clear()
	paused = true
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 1_500_000:
		await process_frame

	var during := 0
	var paused_true := 0
	for e in _tick_log:
		during += 1
		if e[1]: paused_true += 1
	print("physics ticks during pause: %d   (of which tree.paused==true: %d)" % [during, paused_true])
	if during > 0:
		var gaps := []
		for i in range(1, mini(_tick_log.size(), 12)):
			gaps.append(int((_tick_log[i][0] - _tick_log[i-1][0]) / 1000.0))
		print("  gaps between those ticks (ms): ", gaps)
	Input.action_release("move_right")
	quit()
