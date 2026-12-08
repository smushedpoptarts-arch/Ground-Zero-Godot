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
	for k in 2: await process_frame
	p.global_position = Vector2.ZERO
	for deg in [0, 90, 135, 170, 179, 181, 200, 270]:
		piv.rotation = deg_to_rad(float(deg))
		w._drawn_gun = ""
		w._refresh_weapon_facing()
		await process_frame
		print("aim %3d | pivot_rot %+7.2f | _left_wanted %s | spr.flip_v %s" % [
			deg, piv.rotation, str(w._left_wanted), str(spr.flip_v)])
	quit()
