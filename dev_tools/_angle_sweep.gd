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
	var muz: Marker2D = p.get_node("WeaponPivot/Muzzle")
	p.set_physics_process(false)
	var worst := 0.0
	for t in [0, 1, 2, 3, 4, 5, 6, 7]:
		w.equip(t)
		for k in 2: await process_frame
		p.global_position = Vector2.ZERO
		var line := "%-9s" % w._gun_name()
		for deg in [0, 45, 90, 135, 180, 225, 270, 315]:
			piv.rotation = deg_to_rad(float(deg))
			await process_frame
			# does the muzzle lie on the aim ray? measure the angle between the
			# aim direction and the muzzle's offset from the player
			var m: Vector2 = muz.global_position - p.global_position
			var aim: Vector2 = Vector2.RIGHT.rotated(piv.global_rotation)
			var perp: float = absf(m.cross(aim.normalized()))
			worst = maxf(worst, perp)
			line += " %4.1f" % perp
		print("%s   | worst off-axis %.1f px" % [line, worst])
	print("WORST off-axis across every gun and angle: %.2f px" % worst)
	quit()
