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
	w.equip(3)
	for k in 2: await process_frame
	var g: Dictionary = SF.GUNS["flame"]
	print("flame table: right=%s left=%s" % [g["right"], g["left"]])
	print("flame hand_r %s tip_r %s | hand_l %s tip_l %s" % [str(g["hand_r"]), str(g["tip_r"]), str(g["hand_l"]), str(g["tip_l"])])
	for rot in [0.0, PI]:
		piv.rotation = rot
		w._left_wanted = (rot != 0.0)
		w._drawn_gun = ""
		w._refresh_weapon_facing()
		p.global_position = Vector2.ZERO
		await process_frame
		var hand: Vector2 = g["hand_l" if rot != 0.0 else "hand_r"]
		var tip: Vector2 = g["tip_l" if rot != 0.0 else "tip_r"]
		var sc: float = spr.scale.x
		var hand_rel: Vector2 = (spr.global_position + hand * sc - p.global_position).round()
		var tip_rel: Vector2 = (spr.global_position + tip * sc - p.global_position).round()
		print("aim %-5s flip_h=%s | hand %-10s tip %-14s muzzle %s" % [
			"left" if rot != 0.0 else "right", str(spr.flip_h), str(hand_rel), str(tip_rel),
			str((muz.global_position - p.global_position).round())])
	quit()
