extends Node

## Where is the barrel actually drawn, and where is the muzzle marker?
## Both measured from the player, in screen space, for each aim.

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().process_frame
	var p = get_tree().get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var spr: Sprite2D = p.get_node("WeaponPivot/WeaponSprite")
	var muz: Marker2D = p.get_node("WeaponPivot/Muzzle")
	for d in [["right", 0.0], ["left", PI]]:
		piv.rotation = d[1]
		w._refresh_weapon_facing()
		var barrel_x: float = 56.0 if d[0] == "right" else 0.0
		var barrel_world: Vector2 = spr.global_transform * Vector2(barrel_x, 8.0)
		print("aim %-5s rot %+.2f | sprite.pos %-14s | barrel-from-player %-14s muzzle-from-player %s" % [
			d[0], piv.rotation, str(spr.position),
			str((barrel_world - p.global_position).round()),
			str((muz.global_position - p.global_position).round())])
	get_tree().quit()
