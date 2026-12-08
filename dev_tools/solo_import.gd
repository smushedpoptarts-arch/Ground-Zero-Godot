extends SceneTree

## Import ONE file, so the 18k assets in the folder do not have to be scanned.

func _init() -> void:
	var src := "res://assets/player/cyber/cyber_atlas.png"
	var ok := ResourceLoader.load_threaded_request(src) != OK
	print("requested import for ", src)
	quit()
