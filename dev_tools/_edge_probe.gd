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
	print("E7 player children:")
	for c in p.get_children():
		if c is Node2D:
			print("   %-16s pos %s" % [c.name, str((c as Node2D).position)])
	print("E8 piv.pos %s piv.global %s | spr.pos %s" % [str(piv.position), str(piv.global_position), str(spr.position)])
	print("E9 spr expected pos %s" % str((-Vector2(197,131) * 0.186335)))
	quit()
