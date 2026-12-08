extends SceneTree

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	var st = p.get_node("PlayerStats")
	var hp = p.get_node("Health")
	p.set_physics_process(false)
	w.equip(0)
	print("before: multishot(0)=%d  shots_in_gun=%d" % [st.get_multishot(0), 1 + st.get_multishot(0)])
	st.apply_upgrade("multishot", hp, 0)
	print("after1: multishot(0)=%d block=%s" % [st.get_multishot(0), str(st.per_weapon.get(0, {}).get("multishot", "MISSING"))])
	st.apply_upgrade("multishot", hp, 0)
	print("after2: multishot(0)=%d" % st.get_multishot(0))
	# count bullets actually spawned per trigger pull
	var parent = p.get_parent()
	var bullets = parent.get_node_or_null("Bullets")
	print("bullets container: %s" % str(bullets))
	if bullets != null:
		var before: int = bullets.get_child_count()
		w._fire_rifle()
		await process_frame
		print("bullets spawned by one trigger pull: %d (expected %d)" % [
			bullets.get_child_count() - before, 1 + st.get_multishot(0)])
	quit()
