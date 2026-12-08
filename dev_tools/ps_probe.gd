extends SceneTree

func _init() -> void:
	var all := ProjectSettings.get_property_list()
	var found := 0
	for p in all:
		var n := String(p.get("name", ""))
		if n.contains("boot_splash"):
			print("KEY: ", n)
			found += 1
			if found > 12: break
	print("total boot_splash keys = ", found)
	quit()
