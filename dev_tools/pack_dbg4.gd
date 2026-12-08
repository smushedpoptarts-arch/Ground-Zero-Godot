extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var PackAnim = load("res://scripts/pack_anim.gd")
	var base := "res://assets/Zombie_Villager_1/PNG/PNG Sequences/Walking"
	var files: Array = PackAnim._clean(PackAnim._pngs(base))
	print("first file: ", files[0], " type=", typeof(files[0]))
	var p: String = base + "/" + String(files[0])
	print("path: ", p)
	var bytes := FileAccess.get_file_as_bytes(p)
	print("bytes: ", bytes.size())
	var img := Image.new()
	print("decode: ", img.load_png_from_buffer(bytes))
	print("used: ", img.get_used_rect())
	quit()
