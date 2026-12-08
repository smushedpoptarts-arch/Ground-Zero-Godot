extends SceneTree

func _init() -> void:
	var keys := [
		"application/config/boot_splash+/logo/logo_type",
		"application/config/boot_splash+/logo/image",
		"application/config/boot_splash+/logo/size_percent",
		"application/config/boot_splash+/logo/show_fallback_logo",
		"application/config/boot_splash+/background/image",
		"application/config/boot_splash+/background/mode",
	]
	for k in keys:
		var v = ProjectSettings.get_setting(k, "<MISSING>")
		print(k, " = ", v)
	var p := "res://emerald decay universe.png"
	print("logo file loads = ", ResourceLoader.exists(p))
	quit()
