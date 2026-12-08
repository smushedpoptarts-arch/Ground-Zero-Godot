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
	var tex: Texture2D = spr.texture
	var wpx: float = float(tex.get_width())
	var hpx: float = float(tex.get_height())
	var sc: float = spr.scale.x
	for rot in [0.0, PI]:
		piv.rotation = rot
		await process_frame
		var o: Vector2 = spr.global_position - p.global_position
		var mag: Vector2 = o + Vector2(wpx * 0.55, hpx * 0.92) * sc
		var scope: Vector2 = o + Vector2(wpx * 0.47, hpx * 0.05) * sc
		# screen-up check: in screen space, +y is down. A correct gun has the
		# mag on the lower side relative to the barrel line, in world space.
		print("aim %-5s flip_v=%s | mag %-14s scope %-14s | mag is %s than scope" % [
			"left" if rot != 0.0 else "right", str(spr.flip_v),
			str(mag.round()), str(scope.round()),
			"lower" if mag.y > scope.y else "HIGHER"])
	quit()
