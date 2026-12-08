extends SceneTree
func _init() -> void:
	for f in ["res://scripts/weapon_wheel.gd", "res://scripts/exit_portal.gd", "res://scripts/city_builder.gd"]:
		var s = load(f)
		print(f.get_file(), " -> ", "OK" if s != null else "FAILED")
	quit()
