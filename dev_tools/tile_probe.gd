extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var TS = load("res://scripts/tile_set_data.gd")
	print("sheet: ", TS.sheet())
	print("index entries: ", TS.index().size())
	for n in ["ground_asphalt_a","ground_sidewalk_a","ground_grass_overgrown"]:
		var t = TS.tile(n)
		print(n, " -> ", t, " region=", t.region if t else "-")
	# Now what does the city actually create?
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(2.5).timeout
	var city = game.get_node_or_null("World/City")
	if city == null:
		for n in game.find_children("City","",true,false):
			city = n
			break
	print("city: ", city)
	if city:
		var roads = city.get_node_or_null("Roads")
		print("roads children: ", roads.get_child_count() if roads else -1)
		var blocks = city.get_node_or_null("Blocks")
		print("blocks children: ", blocks.get_child_count() if blocks else -1)
		var tex_count := 0
		if roads:
			for c in roads.get_children():
				if c is Sprite2D and c.texture != null:
					tex_count += 1
		print("road sprites with texture: ", tex_count)
	quit()
