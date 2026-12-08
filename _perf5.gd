extends SceneTree
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var ps = load("res://scenes/main.tscn")
	var main = ps.instantiate()
	get_root().add_child(main)
	current_scene = main
	await process_frame
	for i in 250:
		await process_frame
	var t := Time.get_ticks_usec()
	for i in 120:
		await process_frame
	print("AFTER FIX avg = %.2f ms/frame" % ((Time.get_ticks_usec()-t)/1000.0/120.0))
	var radar = _find(main, "enemy_radar")
	if radar:
		print("radar redraw_per_second = ", radar.redraw_per_second)
		print("radar cached enemies = ", radar._enemies.size())
	quit()
func _find(n: Node, s: String) -> Node:
	if n.get_script() != null and String(n.get_script().resource_path).get_file() == s + ".gd":
		return n
	for ch in n.get_children():
		var r := _find(ch, s)
		if r: return r
	return null
