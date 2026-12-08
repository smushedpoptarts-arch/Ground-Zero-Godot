extends Control

## THE LOADOUT — the kit-out screen, before a run.
##
## Opened by the main menu the moment a mode is chosen. Two halves, side by
## side:
##
##   LEFT  — GUN. Every gun in the game, with its real numbers. Guns the store
##           has not unlocked show as ???? with the survivor level they need,
##           exactly like the shop does, so the two screens read the same way.
##           ONE gun goes into a run.
##   RIGHT — KIT, in two slots: ONE lethal (thrown: sparkler bombs) and ONE
##           tactical (a body effect: shield, cloak, drone, revive, aura, mod
##           slot). Each slot takes a single item. Buying more of that item in
##           the shop raises its level, which is how strong the one you carry
##           is. You cannot take a lethal in the tactical slot or the other way
##           round.
##
## The bottom bar shows the XP you have, the XP the kit costs, and what is left.
## START RUN spends the kit and launches the mode.
##
## Built in code rather than as a scene, so adding a gun to player_weapon.gd's
## Type enum or an item to SupplyCache.STOCK is all it takes to appear here.

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")

signal closed
## BACK: the player changed their mind and nothing should launch.
signal cancelled

var _root: VBoxContainer
var _header: Label
var _wallet: Label
var _guns_list: VBoxContainer
var _kit_list: VBoxContainer
var _launch: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Sits over everything, above the menu's own art.
	z_index = 100
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	SupplyCache.changed.connect(_refresh)
	_refresh()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.02, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 12)
	margin.add_child(_root)

	_header = Label.new()
	_header.text = "LOADOUT"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.add_theme_font_size_override("font_size", 38)
	_root.add_child(_header)

	_wallet = Label.new()
	_wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wallet.add_theme_font_size_override("font_size", 18)
	_wallet.add_theme_color_override("font_color", Color(0.85, 0.80, 0.45))
	_root.add_child(_wallet)

	# Two columns: the gun on the left, the kit on the right.
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 20)
	_root.add_child(columns)

	_guns_list = _column(columns, "GUN  —  one")
	_kit_list = _column(columns, "LETHAL  +  TACTICAL  —  one each")

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	_root.add_child(buttons)

	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 46)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void:
		cancelled.emit()
		visible = false
	)
	buttons.add_child(back)

	_launch = Button.new()
	_launch.text = "START RUN"
	_launch.custom_minimum_size = Vector2(0, 46)
	_launch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Closing without a cancel is how the menu knows to launch the mode.
	_launch.pressed.connect(func() -> void:
		closed.emit()
		visible = false
	)
	buttons.add_child(_launch)


## One titled, scrolling column. Returns the list to fill.
func _column(parent: HBoxContainer, title: String) -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 6)
	parent.add_child(outer)

	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 18)
	heading.add_theme_color_override("font_color", Color(0.55, 0.75, 0.50))
	outer.add_child(heading)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	return list


func _refresh() -> void:
	if _guns_list == null:
		return

	var chosen: int = SupplyCache.starting_weapon()
	_header.text = "LOADOUT  —  %s" % String(PlayerWeaponScript.WEAPON_NAMES[chosen])
	_wallet.text = "%d XP   ·   Survivor Lv %d   ·   kit: %s" % [
		SupplyCache.spendable(), SupplyCache.survivor_level, _kit_summary()
	]

	for child in _guns_list.get_children():
		child.queue_free()
	for child in _kit_list.get_children():
		child.queue_free()

	for type in PlayerWeaponScript.Type.values():
		_guns_list.add_child(_gun_row(int(type)))
	for entry in SupplyCache.STOCK:
		var row := _kit_row(entry)
		if row != null:
			_kit_list.add_child(row)


## The two slots, spelled out for the wallet line.
func _kit_summary() -> String:
	var lethal := SupplyCache.slot_label(SupplyCache.SLOT_LETHAL)
	var tactical := SupplyCache.slot_label(SupplyCache.SLOT_TACTICAL)
	return "%s  /  %s" % [lethal, tactical]


## ---- the gun column --------------------------------------------------------

func _gun_row(type: int) -> Control:
	var unlocked: bool = SupplyCache.weapon_unlocked(type)
	var equipped: bool = unlocked and SupplyCache.starting_weapon() == type

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(0, 52)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)

	var name_label := Label.new()
	name_label.text = String(PlayerWeaponScript.WEAPON_NAMES[type]) if unlocked else "???"
	name_label.add_theme_font_size_override("font_size", 19)
	if not unlocked:
		name_label.add_theme_color_override("font_color", Color(0.42, 0.45, 0.42))
	text.add_child(name_label)

	var detail := Label.new()
	detail.add_theme_font_size_override("font_size", 13)
	detail.add_theme_color_override("font_color", Color(0.72, 0.76, 0.70))
	if not unlocked:
		detail.text = "Unlocks at survivor level %d" % _unlock_level_for(type)
		detail.add_theme_color_override("font_color", Color(0.55, 0.58, 0.52))
	else:
		detail.text = "DMG %d   ·   RANGE %s   ·   %.1f/s" % [
			int(PlayerWeaponScript.BASE_DAMAGE[type]),
			"inf" if float(PlayerWeaponScript.WEAPON_RANGE[type]) < 0.0
				else str(int(PlayerWeaponScript.WEAPON_RANGE[type])),
			1.0 / maxf(float(PlayerWeaponScript.FIRE_RATES[type]), 0.001),
		]
		# The real ladder stays visible while everything is unlocked for testing.
		var needs := _unlock_level_for(type)
		if needs > 1:
			detail.text += "   ·   needs Lv %d" % needs
	text.add_child(detail)

	var pick := Button.new()
	pick.custom_minimum_size = Vector2(110, 40)
	if not unlocked:
		pick.text = "LOCKED"
		pick.disabled = true
	elif equipped:
		pick.text = "EQUIPPED"
		pick.disabled = true
	else:
		pick.text = "EQUIP"
		pick.pressed.connect(func() -> void:
			if SupplyCache.choose_weapon(type):
				SoundManager.play(&"click")
				_refresh()
		)
	box.add_child(pick)
	return box


## The survivor level a gun needs. Read from the store's own stock entries, so
## the two screens can never disagree about when a gun opens.
func _unlock_level_for(type: int) -> int:
	var stock_id := ""
	match type:
		PlayerWeaponScript.Type.SMG:
			stock_id = "gun_smg"
		PlayerWeaponScript.Type.SNIPER:
			stock_id = "gun_sniper"
		PlayerWeaponScript.Type.REVOLVER:
			stock_id = "gun_revolver"
		PlayerWeaponScript.Type.GRENADE:
			stock_id = "gun_grenade"
		_:
			return 1
	return SupplyCache.unlock_level(stock_id)


## ---- the kit column --------------------------------------------------------

## One line of the kit list: what it is, what it does, whether it is in its
## slot, and the button that puts it there. One lethal and one tactical, no
## more: taking one clears whatever was in that slot.
func _kit_row(entry: Dictionary) -> Control:
	var id := String(entry["id"])
	var slot := String(entry.get("slot", ""))
	# Anything without a slot is not carried into a run: it is a permanent
	# unlock (a gun, a mod slot), not something you pack.
	if slot == "":
		return null
	var unlocked: bool = SupplyCache.is_unlocked(id)
	var equipped: bool = SupplyCache.carried(id) > 0
	var level: int = SupplyCache.count(id)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(0, 52)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)

	var name_label := Label.new()
	name_label.text = String(entry["label"]) if unlocked else "???"
	name_label.add_theme_font_size_override("font_size", 18)
	if not unlocked:
		name_label.add_theme_color_override("font_color", Color(0.42, 0.45, 0.42))
	text.add_child(name_label)

	var detail := Label.new()
	detail.add_theme_font_size_override("font_size", 13)
	detail.add_theme_color_override("font_color", Color(0.72, 0.76, 0.70))
	if not unlocked:
		detail.text = "Unlocks at survivor level %d" % SupplyCache.unlock_level(id)
		detail.add_theme_color_override("font_color", Color(0.55, 0.58, 0.52))
	elif level <= 0:
		detail.text = "Not owned  ·  buy it in the Supply Cache"
		detail.add_theme_color_override("font_color", Color(0.55, 0.58, 0.52))
	else:
		detail.text = "%s  ·  Lv %d" % [String(entry["detail"]), level]
		var needs := SupplyCache.unlock_level(id)
		if needs > 1:
			detail.text += "  ·  needs Lv %d" % needs
	text.add_child(detail)

	var pick := Button.new()
	pick.custom_minimum_size = Vector2(110, 40)
	if not unlocked:
		pick.text = "LOCKED"
		pick.disabled = true
	elif level <= 0:
		pick.text = "NOT OWNED"
		pick.disabled = true
	elif equipped:
		pick.text = "SLOTTED"
		pick.disabled = true
	else:
		pick.text = "SLOT IT"
		pick.pressed.connect(func() -> void:
			if SupplyCache.equip_item(id):
				SoundManager.play(&"click")
				_refresh()
		)
	box.add_child(pick)
	return box
