extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var PackAnim = load("res://scripts/pack_anim.gd")
	print("has_pack: ", PackAnim.has_pack("Zombie_Villager_1"))
	var f = PackAnim.frames_for_pack("Zombie_Villager_1", 8.0)
	print("frames null: ", f == null)
	if f != null:
		print("anims: ", f.get_animation_names())
	quit()
