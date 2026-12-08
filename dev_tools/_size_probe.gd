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
	p.global_position = Vector2.ZERO
	piv.rotation = 0.0
	for t in [0, 1, 2, 3, 4, 5, 6, 7]:
		w.equip(t)
		for k in 2: await process_frame
		var tex: Texture2D = spr.texture
		var drawn_w: float = tex.get_width() * spr.scale.x
		var drawn_h: float = tex.get_height() * spr.scale.y
		var origin: Vector2 = spr.global_position - p.global_position
		print("%-9s | spr.pos %-20s | scale %.4f | drawn %.0fx%.0f px | origin from player %s" % [
			w._gun_name(), str(spr.position.round()), spr.scale.x, drawn_w, drawn_h, str(origin.round())])
	quit()
