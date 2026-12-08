extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(2.0).timeout
	var p = get_first_node_in_group("player")
	var bs = p.get_node("AnimatedSprite2D")
	var ws = p.get_node("WeaponPivot/WeaponSprite")
	var piv = p.get_node("WeaponPivot")
	print("pivot rot=", piv.rotation, " pivot scale=", piv.scale)
	print("gun centered=", ws.centered, " offset=", ws.offset)
	print("gun region=", ws.region_enabled, " rect=", ws.region_rect)
	print("gun local pos=", ws.position)
	print("gun global scale=", ws.global_scale)
	quit()
