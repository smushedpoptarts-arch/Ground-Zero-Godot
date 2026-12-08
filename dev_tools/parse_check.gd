extends SceneTree

func _init() -> void:
	var files := [
		"res://scripts/supply_cache.gd",
		"res://scripts/sparkler_bomb.gd",
		"res://scripts/player_weapon.gd",
		"res://scripts/player_stats.gd",
		"res://scripts/Player.gd",
		"res://scripts/level_manager.gd",
		"res://scripts/tile_set_data.gd",
		"res://scripts/city_builder.gd",
		"res://scripts/fx_manager.gd",
	]
	for f in files:
		var s = load(f)
		print(f.get_file(), " -> ", "OK" if s != null else "FAILED")
	quit()
