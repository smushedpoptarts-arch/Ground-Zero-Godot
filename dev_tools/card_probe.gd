extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var stats = load("res://scripts/player_stats.gd").new()
	for t in [0, 1, 2, 3, 4]:
		var ids := []
		# roll many times to see the whole pool
		for i in 60:
			for c in stats.roll_upgrade_choices(3, t):
				if not ids.has(c["id"]): ids.append(c["id"])
		print("weapon ", t, " -> ", ids)
	quit()
