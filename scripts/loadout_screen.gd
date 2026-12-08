extends Control

## THE LOADOUT — which gun you start a run with.
##
## Opened from the main menu, between runs, beside the Supply Cache. Every gun
## in the game is listed; the ones the store has not unlocked yet show as ????
## with the survivor level they need, exactly like the shop does, so the two
## screens read the same way.
##
## Picking a gun saves it to the Supply Cache, and the player starts every run
## with it from then on. In survival that is also the ONLY gun the run has,
## which is the rule player_weapon.equip() enforces on pickups.
##
## Built in code rather than as a scene, so adding a gun to player_weapon.gd's
## Type enum is all it takes for it to appear here.

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")

signal closed

var _root: VBoxContainer
var _list: VBoxContainer
var _header: Label
var _sub: Label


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
	_header.text = "LOADOUT"
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header.add_theme_font_size_override("font_size", 40)
	_root.add_child(_header)

	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_size_override("font_size", 18)
	_sub.add_theme_color_override("font_color", Color(0.72, 0.76, 0.70))
	_root.add_child(_sub)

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
	var chosen: int = SupplyCache.starting_weapon()
	_header.text = "LOADOUT  —  %s" % String(PlayerWeaponScript.WEAPON_NAMES[chosen])
	_sub.text = "Survivor Lv %d   ·   the gun you pick is the gun you carry" % SupplyCache.survivor_level

	for child in _list.get_children():
		child.queue_free()

	for type in PlayerWeaponScript.Type.values():
		_list.add_child(_row(int(type)))


## One gun per line: name, its numbers, and either EQUIPPED, EQUIP, or the
## survivor level it needs.
func _row(type: int) -> Control:
	var unlocked: bool = SupplyCache.weapon_unlocked(type)
	var equipped: bool = unlocked and SupplyCache.starting_weapon() == type

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(0, 56)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)

	var name_label := Label.new()
	name_label.text = String(PlayerWeaponScript.WEAPON_NAMES[type]) if unlocked else "???"
	name_label.add_theme_font_size_override("font_size", 20)
	if not unlocked:
		name_label.add_theme_color_override("font_color", Color(0.42, 0.45, 0.42))
	text.add_child(name_label)

	var detail := Label.new()
	detail.add_theme_font_size_override("font_size", 14)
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
	text.add_child(detail)

	var pick := Button.new()
	pick.custom_minimum_size = Vector2(150, 44)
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
