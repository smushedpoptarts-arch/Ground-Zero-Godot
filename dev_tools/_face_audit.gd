extends SceneTree

const SF := preload("res://scripts/sprite_factory.gd")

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
		for left in [false, true]:
			piv.rotation = PI if left else 0.0
			w._left_wanted = not left
			w._drawn_gun = ""
			w._refresh_weapon_facing()
			p.global_position = Vector2.ZERO
			await process_frame
			var g: Dictionary = SF.GUNS[w._gun_name()]
			var hand: Vector2 = g["hand_l" if left else "hand_r"]
			var tip: Vector2 = g["tip_l" if left else "tip_r"]
			var sc: float = spr.scale.x
			var hand_rel: Vector2 = (spr.global_position + hand * sc - p.global_position).round()
			var tip_rel: Vector2 = (spr.global_position + tip * sc - p.global_position).round()
			var muz_rel: Vector2 = (muz.global_position - p.global_position).round()
			var ok: bool = hand_rel.length() < 2.0 and ((tip_rel.x < 0.0) if left else (tip_rel.x > 0.0)) and muz_rel.distance_to(tip_rel) < 2.0
			print("%-10s aim %-5s tex %-18s hand %-10s tip %-14s muzzle %-14s %s" % [
				w._gun_name(), "left" if left else "right", spr.texture.resource_path.get_file(),
				str(hand_rel), str(tip_rel), str(muz_rel), "OK" if ok else "WRONG"])
	quit()
