extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.get_node("GameMode").mode = 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 100: await process_frame
	var p = get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	# Put a stand-in body at 62px so the guns are judged at the real height.
	var body = p.get_node("BodySprite")
	print("player body size=", body.sprite_frames.get_frame_texture(body.animation, 0).get_size() if body.sprite_frames else "none")
	for t in [0, 1, 2, 4]:
		w.equip(t)
		for k in 6: await process_frame
		var tex = w._weapon_sprite.texture
		var sc = w._weapon_sprite.scale
		var drawn = Vector2(tex.get_width(), tex.get_height()) * sc.x
		print("%-9s drawn=%s  sprite_pos=%s  muzzle=%s" % [w._gun_name(), drawn, w._weapon_sprite.position, w._muzzle.position])
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://dev_tools/shot/guns_fit.png")
	quit()
