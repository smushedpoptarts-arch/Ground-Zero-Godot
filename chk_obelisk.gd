extends SceneTree

func _init() -> void:
	var paths := [
		"res://scripts/gravestone_guardian.gd",
		"res://scripts/sheet_anim.gd",
		"res://scripts/enemy_base.gd",
	]
	for p in paths:
		var s := load(p)
		if s == null:
			print("FAIL load: ", p)
		else:
			print("OK load: ", p)
	# now actually build the obelisk frames and report counts
	var Script = load("res://scripts/gravestone_guardian.gd")
	if Script == null:
		print("cannot load guardian")
		quit(1)
		return
	var inst = Script.new()
	var frames = inst._obelisk_frames("res://spritesheets/units/f3_deathobelysk.png")
	if frames == null:
		print("FAIL: frames null")
		quit(1)
		return
	for a in frames.get_animation_names():
		print("anim ", a, " frames=", frames.get_frame_count(a), " loop=", frames.get_animation_loop(a), " fps=", frames.get_animation_speed(a))
	quit(0)
