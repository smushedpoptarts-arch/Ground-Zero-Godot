extends SceneTree

var _p: CharacterBody2D

func _initialize() -> void:
	var cam := Camera2D.new()
	cam.zoom = Vector2(2.6, 2.6)
	root.add_child(cam)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.2, 0.2)
	bg.size = Vector2(4000, 4000)
	bg.position = Vector2(-2000, -2000)
	bg.z_index = -10
	root.add_child(bg)
	_p = (load("res://scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	root.add_child(_p)
	_p.set_physics_process(false)
	_p.set_process(false)
	_p.process_mode = Node.PROCESS_MODE_DISABLED
	_run.call_deferred()

func _run() -> void:
	var guns: Array = [0, 4, 3, 1, 2]
	var angles: Array = [0.0, 45.0, 89.0, 91.0, 135.0, 180.0, 225.0, 269.0, 271.0, 315.0]
	var pw: Node = _p.get_node("PlayerWeapon")
	var piv: Node2D = _p.get_node("WeaponPivot")
	var strip := Image.create(200 * angles.size(), 200 * guns.size(), false, Image.FORMAT_RGBA8)
	for gi in guns.size():
		pw.current_type = guns[gi]
		for i in angles.size():
			var a: float = deg_to_rad(float(angles[i]))
			piv.rotation = a
			_p._face(Vector2.RIGHT.rotated(a))
			_p._update_body_animation()
			pw._apply_visual(pw.current_type)
			for k in 4:
				await RenderingServer.frame_post_draw
			print(angles[i], " rot_after=", rad_to_deg(piv.rotation), " flip=", (piv.get_node("WeaponSprite") as Sprite2D).flip_v)
			var full: Image = root.get_texture().get_image()
			full.convert(Image.FORMAT_RGBA8)
			var c: Vector2i = full.get_size() / 2
			strip.blit_rect(full, Rect2i(c.x - 100, c.y - 100, 200, 200), Vector2i(i * 200, gi * 200))
	strip.save_png("C:/Users/Admin/.abacusai-bot/session-home/aim_strip.png")
	quit()
