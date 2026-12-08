extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var ps = load("res://scenes/main.tscn")
	var main = ps.instantiate()
	get_root().add_child(main)
	current_scene = main
	await process_frame
	for i in 400:
		await process_frame

	await _m("after fix", 200)

	# Confirm the radar still draws: check it queues redraws at ~20 Hz not 60.
	var radar = _find(main, "enemy_radar")
	print("radar found = ", radar != null)
	if radar:
		print("redraw_per_second = ", radar.redraw_per_second)
		print("enemy_refresh_per_second = ", radar.enemy_refresh_per_second)
		print("cached enemies = ", radar._enemies.size())
	quit()

func _m(label: String, frames: int) -> void:
	var t := Time.get_ticks_usec()
	for i in frames:
		await process_frame
	print("%-20s %.2f ms/frame" % [label, (Time.get_ticks_usec()-t)/1000.0/float(frames)])

func _find(n: Node, s: String) -> Node:
	if n.get_script() != null and String(n.get_script().resource_path).get_file() == s + ".gd":
		return n
	for ch in n.get_children():
		var r := _find(ch, s)
		if r: return r
	return null
