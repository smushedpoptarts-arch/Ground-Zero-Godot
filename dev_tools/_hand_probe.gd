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
	for t in [0, 4]:
		w.equip(t)
		for k in 2: await process_frame
		var tex: Texture2D = spr.texture
		var img: Image = tex.get_image()
		var sc: float = spr.scale.x
		var origin: Vector2 = spr.global_position - p.global_position
		# the grip is the densest cluster of ink in the lower-left of the drawing
		var lo := -1
		var hi := -1
		for y in [img.get_height() * 0.82]:
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.15:
					if lo < 0: lo = x
					hi = x
		print("%-9s tex %dx%d | lower-body ink cols %d..%d | origin %s | ink-left edge from player %s | ink-right edge %s" % [
			w._gun_name(), img.get_width(), img.get_height(), lo, hi,
			str(origin.round()),
			str((origin + Vector2(lo * sc, 0)).round()),
			str((origin + Vector2(hi * sc, 0)).round())])
	quit()
