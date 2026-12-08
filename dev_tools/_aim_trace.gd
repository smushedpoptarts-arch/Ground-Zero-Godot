extends Node

## Sweep the aim slowly through the top, the way a player's mouse would, and
## print every texture change. If it chatters, the boundary is the cause.

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().process_frame
	var p = get_tree().get_first_node_in_group("player")
	var w = p.get_node("PlayerWeapon")
	var piv: Node2D = p.get_node("WeaponPivot")
	var spr: Sprite2D = p.get_node("WeaponPivot/WeaponSprite")

	var last := ""
	var changes: Array[String] = []
	# Sweep from -100deg to -80deg (through straight up at -90).
	for step in 60:
		var deg := -100.0 + float(step) * (20.0 / 59.0)
		piv.rotation = deg_to_rad(deg)
		w._refresh_weapon_facing()
		var t: String = spr.texture.resource_path.get_file() if spr.texture else "none"
		if t != last:
			changes.append("%.1fdeg->%s" % [deg, t.replace("rifle_", "").replace(".png", "")])
			last = t
	print("SWEEP changes: ", changes)
	get_tree().quit()
