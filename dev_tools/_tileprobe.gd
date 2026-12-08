extends SceneTree
func _init() -> void:
	var idx := FileAccess.open("res://assets/11UNZIPPED ASSETS/tiles/tile_index.csv", FileAccess.READ)
	var names: Array[String] = []
	while not idx.eof_reached():
		var line := idx.get_line()
		if line.strip_edges().is_empty():
			continue
		var parts := line.split(",")
		if parts.size() >= 2 and parts[1] in ["roads", "residential", "business"]:
			names.append(parts[0])
	var TSD = load("res://scripts/tile_set_data.gd")
	var cols := 6
	var rows := int(ceil(float(names.size()) / float(cols)))
	var out := Image.create(128 * cols, 128 * rows, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.55, 0.15, 0.55, 1.0))
	for i in names.size():
		var tex: AtlasTexture = TSD.tile(names[i])
		if tex == null:
			print("MISSING ", names[i])
			continue
		var full: Image = tex.atlas.get_image()
		if full.is_compressed():
			full.decompress()
		full.convert(Image.FORMAT_RGBA8)
		var reg := full.get_region(Rect2i(int(tex.region.position.x), int(tex.region.position.y), 128, 128))
		out.blit_rect(reg, Rect2i(0, 0, 128, 128), Vector2i((i % cols) * 128, (i / cols) * 128))
	print("NAMES: ", ", ".join(names))
	out.save_png("C:/Users/Admin/.abacusai-bot/session-home/_kit.png")
	quit()
