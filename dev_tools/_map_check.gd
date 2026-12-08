extends SceneTree

## Open the gameplay scene, wait for the city and the wheel to be built, print
## what they look like, and quit. A quick way to see the map without playing.

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	await process_frame
	await create_timer(1.5).timeout
	var city: Node = scene.get_node_or_null("City")
	if city != null:
		var taken: Array = city.get("_taken")
		print("CITY cells=", city.get("_cols"), "x", city.get("_rows"),
			" origin=", city.get("_origin"), " props=", taken.size())
		var layers := []
		for c in city.get_children():
			layers.append("%s(%d)" % [c.name, c.get_child_count()])
		print("CITY layers: ", ", ".join(layers))
	var wheel: Node = get_first_node_in_group("weapon_wheel")
	print("WHEEL present=", wheel != null)
	if wheel != null:
		var player: Node = get_first_node_in_group("player")
		if player != null:
			var w: Node = player.get_node_or_null("PlayerWeapon")
			if w != null:
				print("WHEEL owned=", w.owned)
				wheel.open_wheel()
				await process_frame
				print("WHEEL open=", wheel.visible, " slots=", wheel._slots.size(),
					" slot_px=", wheel._slot_px, " radius=", wheel._radius_px)
				var rects := []
				for s in wheel._slots:
					rects.append("%s@%s" % [s.position, s.size])
				print("WHEEL slots: ", ", ".join(rects))
	# A few more guns, so the wheel is laid out the way it is mid-run.
	if wheel != null:
		var pl: Node = get_first_node_in_group("player")
		if pl != null:
			var pw: Node = pl.get_node_or_null("PlayerWeapon")
			if pw != null:
				for t in [1, 2, 3, 4, 5, 6, 7, 8]:
					if not pw.owned.has(t):
						pw.owned.append(t)
				wheel.open_wheel()
				await process_frame
				print("WHEEL9 slots=", wheel._slots.size(), " px=", wheel._slot_px,
					" radius=", wheel._radius_px)
				var rs := []
				for s2 in wheel._slots:
					rs.append("%s" % [s2.position])
				print("WHEEL9 positions: ", ", ".join(rs))
	quit()
