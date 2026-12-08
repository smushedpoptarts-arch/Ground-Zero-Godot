extends SceneTree
func _init() -> void:
	for a in ["dash", "throw_bomb", "move_left", "fire"]:
		print(a, " exists = ", InputMap.has_action(a))
	quit()
