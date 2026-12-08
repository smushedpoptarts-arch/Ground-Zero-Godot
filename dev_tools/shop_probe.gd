extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 45: await process_frame
	var btn = menu.supply_button
	print("shop button=", btn != null, " text=", btn.text if btn else "-")
	if btn:
		btn.emit_signal("pressed")
		for i in 6: await process_frame
		var panel = menu.supply_panel
		print("panel visible=", panel.visible if panel else "-")
		var cache = root.get_node_or_null("SupplyCache")
		print("cache=", cache != null, " scrap=", cache.scrap if cache else -1,
			" lvl=", cache.survivor_level if cache else -1)
		if cache:
			print("payout for lvl10/400 kills = ", cache.payout_for(10, 400, 1))
			print("stock entries=", cache.STOCK.size())
	quit()
