extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(2.5).timeout
	var breakables := 0
	var groups := []
	for n in root.find_children("*", "", true, false):
		if n.has_method("take_damage") and n is StaticBody2D:
			breakables += 1
		if n.get_script() != null:
			var p: String = n.get_script().resource_path
			if p.contains("gradual_breakable") or p.contains("breakable_item"):
				breakables += 1
	print("breakable nodes: ", breakables)
	var bb = load("res://scripts/breakable_builder.gd")
	var house = bb.create_house(1)
	print("builder house: ", house, " children=", house.get_child_count() if house else -1)
	quit()
