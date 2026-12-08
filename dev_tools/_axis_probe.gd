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
	w.equip(0)
	for k in 2: await process_frame
	p.global_position = Vector2.ZERO
	piv.rotation = 0.0
	await process_frame
	print("X1 spr.pos %s  scale %s  muz.local %s" % [str(spr.position), str(spr.scale), str(muz.position)])
	# where does the sprite's drawn right edge land, in the sprite's own space?
	var right_edge_local: Vector2 = Vector2(spr.texture.get_width(), spr.texture.get_height() * 0.5) * spr.scale
	print("X2 spr right-edge mid (local px*scale) %s" % str(right_edge_local.round()))
	print("X3 spr.to_global(right edge) - player %s" % str((spr.to_global(right_edge_local) - p.global_position).round()))
	print("X4 muzzle global - player %s" % str((muz.global_position - p.global_position).round()))
	print("X5 spr.global_scale %s  spr.global_rotation %+.3f" % [str(spr.global_scale), spr.global_rotation])
	print("X6 piv.global_rotation %+.3f  piv.scale %s" % [piv.global_rotation, str(piv.scale)])
	quit()
