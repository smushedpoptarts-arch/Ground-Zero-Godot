extends SceneTree

const SF := preload("res://scripts/sprite_factory.gd")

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
	for pair in [["rifle_right","rifle_left"], ["pistol_right","pistol_left"]]:
		var ir: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/weapons/%s.png" % pair[0]))
		var il: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/weapons/%s.png" % pair[1]))
		ir.convert(Image.FORMAT_RGBA8)
		il.convert(Image.FORMAT_RGBA8)
		var ww: int = ir.get_width()
		var hh: int = ir.get_height()
		var same := 0
		var total := 0
		for y in hh:
			for x in ww:
				total += 1
				var a: Color = ir.get_pixel(x, y)
				var b: Color = il.get_pixel(ww - 1 - x, y)
				if absf(a.a - b.a) < 0.02:
					same += 1
		print("%-12s vs mirrored %-12s : %d/%d pixels match (%.1f%%)" % [pair[0], pair[1], same, total, 100.0 * float(same) / float(total)])
	quit()
