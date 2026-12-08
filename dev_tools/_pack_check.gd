extends SceneTree

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	p.set_physics_process(false)
	for t in [0, 1, 2, 3, 4, 5, 6, 7]:
		w.equip(t)
		for k in 2: await process_frame
		for left in [false, true]:
			var side: bool = left
			var w2 = w
			w2._left_wanted = not side
			w2._drawn_gun = ""
			w2._refresh_weapon_facing()
			await process_frame
			var spr: Sprite2D = p.get_node("WeaponPivot/WeaponSprite")
			var muz: Marker2D = p.get_node("WeaponPivot/Muzzle")
			var m: Vector2 = muz.global_position
			print("%-10s aim %-5s tex %-18s muzzle_x %7.1f %s" % [
				w._gun_name(), "left" if side else "right", spr.texture.resource_path.get_file(),
				m.x, "OK" if ((m.x < 0.0) if side else (m.x > 0.0)) else "WRONG"])
	quit()
