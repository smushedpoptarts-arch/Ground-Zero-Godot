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
	for t in [0, 1, 2, 3, 4, 5, 6, 7]:
		w.equip(t)
		for k in 2: await process_frame
		p.global_position = Vector2.ZERO
		piv.rotation = 0.0
		await process_frame
		var drawn: Vector2 = Vector2(spr.texture.get_width(), spr.texture.get_height()) * spr.scale
		var o: Vector2 = spr.global_position - p.global_position
		var reach: Vector2 = muz.global_position - p.global_position
		print("%-9s drawn %3.0fx%2.0f | origin %-14s | muzzle %-14s | on axis %s" % [
			w._gun_name(), drawn.x, drawn.y, str(o.round()), str(reach.round()),
			"yes" if absf(reach.y) < 0.6 else "NO"])
	# walk test, both sides
	for rot in [0.0, PI]:
		piv.rotation = rot
		p.global_position = Vector2.ZERO
		await process_frame
		var a: Vector2 = (spr.global_position - p.global_position).round()
		for i in 12:
			p.global_position += Vector2(7.0, 5.0)
			await process_frame
		var b: Vector2 = (spr.global_position - p.global_position).round()
		print("walk aim %-5s : offset %s -> %s  %s" % [
			"left" if rot != 0.0 else "right", str(a), str(b),
			"STICKS" if a.distance_to(b) < 2.0 else "DRIFTS"])
	quit()
