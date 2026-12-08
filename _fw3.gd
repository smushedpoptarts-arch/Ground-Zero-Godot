extends SceneTree

var main
var player

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	for i in 200:
		await process_frame

	player = main.get_node("Player")

	# Hold "move_right" down for real, like a player walking
	Input.action_press("move_right")
	await physics_frame
	await physics_frame

	var prev = player.global_position
	var walking := []
	for i in 6:
		await physics_frame
		walking.append(snappedf(player.global_position.distance_to(prev), 0.01))
		prev = player.global_position
	print("WALKING, per-physics-frame: ", walking)

	# now pause exactly like a level up does
	paused = true
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 1_500_000:
		await process_frame
	print("pos while paused: ", player.global_position, "  velocity=", player.velocity)

	paused = false
	prev = player.global_position
	var after := []
	for i in 8:
		await physics_frame
		after.append(snappedf(player.global_position.distance_to(prev), 0.01))
		prev = player.global_position
	print("AFTER UNPAUSE, per-physics-frame: ", after)
	Input.action_release("move_right")
	quit()
