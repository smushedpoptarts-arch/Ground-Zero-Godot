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
	for left in [false, true]:
		piv.rotation = PI if left else 0.0
		w._refresh_weapon_facing()
		await process_frame
		var t: Transform2D = spr.get_global_transform()
		var wd: float = spr.texture.get_width() * spr.scale.x
		var muzzle_tip: Vector2 = t.origin + t.x.normalized() * wd
		var hand_pt: Vector2 = t.origin + t.x.normalized() * (spr.texture.get_width() * 0.0)
		print("%-5s tex %-18s | hand (origin) %-14s | tip %-14s | relative to player %s" % [
			"left" if left else "right", spr.texture.resource_path.get_file(),
			str(t.origin.round()), str(muzzle_tip.round()),
			str((muzzle_tip - p.global_position).round())])
	quit()
