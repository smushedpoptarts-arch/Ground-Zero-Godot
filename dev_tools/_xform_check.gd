extends SceneTree

func _initialize() -> void:
	var p := (load("res://scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	root.add_child(p)
	p.set_physics_process(false)
	_run.call_deferred(p)

func _run(p: CharacterBody2D) -> void:
	var pw: Node = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var spr: Sprite2D = piv.get_node("WeaponSprite")
	var mz: Node2D = piv.get_node("Muzzle")
	for a_deg in [0.0, 60.0, 89.0, 91.0, 120.0, 180.0, 240.0, 269.0, 271.0, 300.0]:
		piv.rotation = deg_to_rad(a_deg)
		pw._refresh_weapon_facing()
		var xf: Transform2D = spr.global_transform
		var centre: Vector2 = xf.origin - p.global_position
		# Top edge of the drawing in world space: flip_v means the drawn top is local +y.
		var top_local: Vector2 = Vector2(0, 1) if spr.flip_v else Vector2(0, -1)
		var top_world: Vector2 = xf.basis_xform(top_local).normalized()
		var barrel_world: Vector2 = xf.basis_xform(Vector2(1, 0)).normalized()
		print("%5.0f  centre=%s  flip_v=%s  barrel=(%.2f,%.2f)  gun_top_points_y=%.2f  muzzle=%s" % [a_deg, centre, spr.flip_v, barrel_world.x, barrel_world.y, top_world.y, mz.global_position - p.global_position])
	quit()
