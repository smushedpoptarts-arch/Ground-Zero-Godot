extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var PackAnim = load("res://scripts/pack_anim.gd")
	var base := "res://assets/Zombie_Villager_1/PNG/PNG Sequences"
	for folder in ["Idle","Walking","Running"]:
		var full: String = base + "/" + folder
		var files: Array = PackAnim._clean(PackAnim._pngs(full))
		print(folder, " -> files=", files.size())
		if files.is_empty():
			continue
		var w = PackAnim._crop_window(files)
		print("   window=", w, " size=", w.size)
	quit()
