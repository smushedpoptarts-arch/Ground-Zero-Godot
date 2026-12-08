extends Control

## THE SUPPLY CACHE — the shop screen.
##
## Opened from the main menu, between runs. Everything here is permanent:
## bought once, carried into every run after. XP collected during a run is the
## currency, and the survivor's permanent level gates what is even on the shelf.
##
## Built in code rather than as a scene, so adding stock means adding one entry
## to SupplyCache.STOCK and nothing else.

const SupplyCacheScript = preload("res://scripts/supply_cache.gd")

signal closed

var _root: VBoxContainer
var _list: VBoxContainer
var _header: Label
var _scrap_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Sits over everything, above the menu's own art.
	z_index = 100
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	SupplyCache.changed.connect(_refresh)
	_refresh()


func _build() -> void:
	# Dim backdrop so the shop sits over the menu.
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.02, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 14)
	margin.add_child(_root)

	_header = Label.new()
	_header.text = "SUPPLY CACHE"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.add_theme_font_size_override("font_size", 40)
	_root.add_child(_header)

	_scrap_label = Label.new()
	_scrap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scrap_label.add_theme_font_size_override("font_size", 20)
	_root.add_child(_scrap_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)

	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 48)
	back.pressed.connect(func() -> void:
		closed.emit()
		visible = false
	)
	_root.add_child(back)


func _refresh() -> void:
	if _list == null:
		return
	_header.text = "SUPPLY CACHE  —  SURVIVOR LV %d" % SupplyCache.survivor_level
	_scrap_label.text = "%d XP banked   ·   %d / %d to next level" % [
		SupplyCache.scrap,
		SupplyCache.survivor_xp,
		SupplyCache.xp_for_next_level(),
	]

	for child in _list.get_children():
		child.queue_free()

	for entry in SupplyCache.STOCK:
		_list.add_child(_row(entry))


## One line per item: name, what it does, price, and a buy button.
func _row(entry: Dictionary) -> Control:
	var id := String(entry["id"])
	var owned: int = SupplyCache.count(id)
	var maxed: bool = owned >= int(entry["max"])
	var unlocked: bool = SupplyCache.is_unlocked(id)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(0, 56)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)

	var name_label := Label.new()
	# Locked stock is a mystery: the silhouette, never the name. The level it
	# needs is the only thing shown, so the player knows what to aim for.
	name_label.text = String(entry["label"]) if unlocked else "???"
	name_label.add_theme_font_size_override("font_size", 20)
	if not unlocked:
		name_label.add_theme_color_override("font_color", Color(0.42, 0.45, 0.42))
	text.add_child(name_label)

	var detail := Label.new()
	detail.add_theme_font_size_override("font_size", 14)
	detail.add_theme_color_override("font_color", Color(0.72, 0.76, 0.70))
	# Locked stock tells the player what to do about it, rather than hiding.
	if not unlocked:
		detail.text = "Unlocks at survivor level %d" % SupplyCache.unlock_level(id)
		detail.add_theme_color_override("font_color", Color(0.55, 0.58, 0.52))
	else:
		detail.text = String(entry["detail"])
	# The real ladder is always on screen, even while everything is unlocked for
	# testing, so the survivor level each item wants is never hidden.
	var needs: int = SupplyCache.unlock_level(id)
	if needs > 1:
		detail.text += "   ·   needs Lv %d" % needs
	text.add_child(detail)

	var owned_label := Label.new()
	owned_label.text = "%d / %d" % [owned, int(entry["max"])]
	owned_label.add_theme_font_size_override("font_size", 15)
	owned_label.custom_minimum_size = Vector2(64, 0)
	owned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(owned_label)

	var buy := Button.new()
	buy.custom_minimum_size = Vector2(150, 44)
	if maxed:
		buy.text = "OWNED"
		buy.disabled = true
	elif not unlocked:
		buy.text = "LOCKED"
		buy.disabled = true
	else:
		buy.text = "%d XP" % SupplyCache.price(id)
		buy.disabled = not SupplyCache.can_buy(id)
		buy.pressed.connect(func() -> void:
			if SupplyCache.buy(id):
				SoundManager.play(&"click")
				_refresh()
		)
	box.add_child(buy)
	return box
