extends SceneTree

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player") as Node2D
	var w = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var muz: Marker2D = p.get_node("WeaponPivot/Muzzle")
	p.set_physics_process(false)
	w.equip(0)
	for rot in [0.0, PI]:
		piv.rotation = rot
		w._left_wanted = (rot != 0.0)
		w._drawn_gun = ""
		w._refresh_weapon_facing()
		p.global_position = Vector2.ZERO
		await process_frame
		print("rot %+.2f muz.local %-16s muz.rot %+.3f muz.scale %s muz.global %s" % [
			rot, str(muz.position), muz.rotation, str(muz.scale), str(muz.global_position.round())])
	quit()
