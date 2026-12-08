extends SceneTree

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player") as Node2D
	var w = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var spr: Sprite2D = p.get_node("WeaponPivot/WeaponSprite")
	p.set_physics_process(false)
	w.equip(0)
	for rot in [0.0, PI]:
		piv.rotation = rot
		w._left_wanted = (rot != 0.0)
		w._drawn_gun = ""
		w._refresh_weapon_facing()
		p.global_position = Vector2.ZERO
		for k in 3: await process_frame
		var a: Vector2 = (spr.global_position - p.global_position).round()
		for i in 10:
			p.global_position += Vector2(6.0, 4.0)
			await process_frame
		var b: Vector2 = (spr.global_position - p.global_position).round()
		print("aim %-5s | offset at start %-12s | offset after walking %-12s | %s" % [
			"left" if rot != 0.0 else "right", str(a), str(b),
			"STICKS" if a.distance_to(b) < 2.0 else "DRIFTS"])
	quit()
