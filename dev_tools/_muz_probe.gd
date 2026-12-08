extends SceneTree

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var muz: Marker2D = p.get_node("WeaponPivot/Muzzle")
	p.set_physics_process(false)
	w.equip(0)
	for left in [false, true]:
		piv.rotation = 0.0
		w._left_wanted = not left
		w._drawn_gun = ""
		w._refresh_weapon_facing()
		print("Q aim=%-5s muz.pos %-16s piv.rot %+.3f  muz.global %s" % [
			"left" if left else "right", str(muz.position), piv.rotation, str(muz.global_position.round())])
	quit()
