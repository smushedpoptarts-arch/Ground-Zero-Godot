extends SceneTree

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player")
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
		print("rot %+.2f -> spr.pos %-22s spr.rot %+.3f  spr.global_rot %+.3f  spr.to_global(hand) %s" % [
			rot, str(spr.position), spr.rotation, spr.global_rotation,
			str(spr.to_global(Vector2.ZERO).round())])
	quit()
