extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var PackAnim = load("res://scripts/pack_anim.gd")
	for pack in ["Zombie_Villager_1","Skeleton_Warrior_1","Minotaur_1","Seer_1","Fallen_Angels_1","Necromancer_of_the_Shadow_1"]:
		var t0 := Time.get_ticks_msec()
		var f = PackAnim.frames_for_pack(pack, 8.0)
		var ms := Time.get_ticks_msec() - t0
		if f == null:
			print(pack, " FAILED")
		else:
			var anims: PackedStringArray = f.get_animation_names()
			var sizes := []
			for a in anims:
				sizes.append("%s=%d" % [a, f.get_frame_count(StringName(a))])
			print(pack, " OK ", ms, "ms  ", ", ".join(sizes))
	quit()
