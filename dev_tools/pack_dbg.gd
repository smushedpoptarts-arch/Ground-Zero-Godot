extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var PackAnim = load("res://scripts/pack_anim.gd")
	var base := "res://assets/Zombie_Villager_1/PNG/PNG Sequences/Walking"
	var dir := DirAccess.open(base)
	print("dir open: ", dir != null)
	if dir:
		var fs := []
		for f in dir.get_files():
			if f.to_lower().ends_with(".png"):
				fs.append(f)
		print("pngs found: ", fs.size())
		fs.sort()
		var p: String = base + "/" + String(fs[0])
		var raw := FileAccess.get_file_as_bytes(p)
		print("bytes: ", raw.size())
		var img := Image.new()
		var err := img.load_png_from_buffer(raw)
		print("decode err: ", err, " size: ", img.get_size())
		print("used rect: ", img.get_used_rect())
	quit()
