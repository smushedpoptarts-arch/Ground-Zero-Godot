extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var S = load("res://scripts/sprite_factory.gd")
	var pivot := Node2D.new()
	var spr := Sprite2D.new()
	var muz := Marker2D.new()
	pivot.add_child(spr); pivot.add_child(muz)
	root.add_child(pivot)
	await process_frame

	# Does the FLAMETHROWER go through setup_gun, or its own path?
	print("has setup_flamethrower: ", S.has_method("setup_flamethrower"))

	for left in [false, true]:
		pivot.rotation = PI if left else 0.0
		S.setup_gun(spr, muz, pivot, "rifle", left)
		await process_frame
		var grip_world = spr.to_global(spr.position)
		var muz_world = muz.to_global(Vector2.ZERO)
		print("left=%-5s  sprite.pos=%s  flip_h=%s  rot=%.2f  muzzle.local=%s" % [
			str(left), spr.position, str(spr.flip_h), spr.rotation, muz.position])
	quit()
