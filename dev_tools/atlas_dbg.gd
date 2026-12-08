extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var raw := FileAccess.get_file_as_bytes("res://assets/player/cyber/cyber_atlas.png")
	print("bytes=", raw.size())
	var img := Image.new()
	var err := img.load_png_from_buffer(raw)
	print("decode err=", err, " size=", img.get_size())
	# What is in cell 0,0 as Godot sees it?
	var cell := img.get_region(Rect2i(0, 0, 288, 288))
	print("cell used rect=", cell.get_used_rect())
	cell.save_png("res://dev_tools/shot/godot_cell0.png")
	# And a middle cell, to see if rows are shifted
	var mid := img.get_region(Rect2i(288, 0, 288, 288))
	print("cell1 used rect=", mid.get_used_rect())
	quit()
