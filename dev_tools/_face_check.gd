extends SceneTree

## Load the real main scene, point the gun right and then left, and print which
## drawing was loaded, where the sprite sits, and where the muzzle ended up
## relative to the player. Aiming left the muzzle MUST be to the player's left.

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	var p = root.get_tree().get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var spr: Sprite2D = p.get_node("WeaponPivot/WeaponSprite")
	var muz: Marker2D = p.get_node("WeaponPivot/Muzzle")
	for t in [0, 1, 2, 3, 4, 5, 6, 7]:
		w.equip(t)
		for k in 3: await process_frame
		for d in [["right", 0.0], ["left", PI]]:
			piv.rotation = d[1]
			w._refresh_weapon_facing()
			var tex_name: String = spr.texture.resource_path.get_file() if spr.texture else "NONE"
			var rel: Vector2 = (muz.global_position - p.global_position).round()
			print("DBG piv_rot %.2f piv_scale %s spr_scale %s" % [piv.global_rotation, str(piv.scale), str(spr.scale)])
			print("%-12s aim %-5s tex %-20s flip_h %s rot %.2f muzzle-from-player %s" % [
				w._gun_name(), d[0], tex_name, str(spr.flip_h), spr.rotation, str(rel)])
	quit()
