extends CanvasLayer

## Weapon wheel. Hold the swap button to open it, point the stick (or the
## d-pad) at a slot and let go to switch. It shows the icon and the stats of
## every gun in the loadout, so the trade-off is visible before you pick.
##
## The wheel is the ONLY thing that reads the swap button: the HUD opens it and
## the wheel closes itself on release. Player.gd no longer switches weapon on
## the same press, so a press can never both swap the gun and open the wheel.
##
## The ring is laid out from the number of guns, not from a fixed radius: the
## slot and the radius are both derived from the count so two slots can never
## touch, and the whole ring is scaled to fit whatever screen it opens on.

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")

## The largest a slot gets, and the largest the ring gets. Both shrink to fit
## the screen; neither grows past this.
@export var wheel_radius: float = 150.0
@export var slot_size: float = 104.0

## The smallest a slot may get before the ring stops growing instead.
const SLOT_MIN := 76.0
## Room a slot needs beyond its own width, as a share of it, so slots never
## close up on each other.
const SLOT_GAP := 1.16
## The ring never grows past this, or the outer slots leave the screen.
const RADIUS_MAX := 340.0
## The ring's centre sits a little below the middle of the screen, so the
## title has room above it.
const CENTRE_DROP := 18.0

var _slot_px: float = 104.0
var _radius_px: float = 150.0

var _open: bool = false
var _weapon: Node
var _player: Node
var _root: Control
var _title: Label
var _hint: Label
var _slots: Array[Control] = []
var _selected: int = 0


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("weapon_wheel")
	_build_ui()
	visible = false


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "WheelRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Dim the game behind the wheel.
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	_title = Label.new()
	_title.text = "WEAPONS"
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.offset_left = -160.0
	_title.offset_right = 160.0
	_title.offset_top = 34.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", GameUITheme.FONT_HEAD)
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color(0.95, 0.9, 0.7))
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_title.add_theme_constant_override("outline_size", 6)
	_root.add_child(_title)

	_hint = Label.new()
	_hint.text = "point, then let go"
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -200.0
	_hint.offset_right = 200.0
	_hint.offset_top = -56.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.8, 0.82, 0.75))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_hint.add_theme_constant_override("outline_size", 4)
	_root.add_child(_hint)


## Open the wheel and lay out a slot for each gun in the loadout.
func open_wheel() -> void:
	_bind()
	if _weapon == null:
		return
	_clear_slots()

	var owned: Array = _weapon.owned
	if owned.is_empty():
		return
	var current: int = owned.find(_weapon.current_type)
	_selected = maxi(current, 0)

	var view := get_viewport().get_visible_rect().size
	_root.size = view
	var centre := view * 0.5 + Vector2(0.0, CENTRE_DROP)
	_fit_ring(owned.size(), view)

	for i in owned.size():
		var slot := _make_slot(int(owned[i]), i == _selected)
		_root.add_child(slot)
		_slots.append(slot)
		var pos := centre
		if owned.size() > 1:
			pos = centre + _slot_dir(i, owned.size()) * _radius_px
		slot.position = pos - Vector2(_slot_px, _slot_px) * 0.5
		slot.size = Vector2(_slot_px, _slot_px)

	_open = true
	visible = true
	_highlight()


## The direction of a slot on the ring. Slot 0 is at the top and the rest run
## clockwise, so "up" is always the first gun.
func _slot_dir(index: int, count: int) -> Vector2:
	if count <= 1:
		return Vector2.ZERO
	var angle := -PI * 0.5 + (TAU / float(count)) * float(index)
	return Vector2(cos(angle), sin(angle))


## Work out the slot size and the ring radius for `count` guns.
##
## Two slots on a circle sit (TAU / count) radians apart, so the chord between
## neighbouring centres is 2 * r * sin(PI / count). The chord has to clear the
## slot's diagonal, or the boxes overlap. So the radius comes from the count,
## the slot only shrinks down to SLOT_MIN, and the whole ring is then scaled to
## whatever room the screen has. That is what keeps nine guns readable instead
## of piled on top of each other.
func _fit_ring(count: int, viewport_size: Vector2) -> void:
	if count <= 1:
		_slot_px = slot_size
		_radius_px = wheel_radius
		return

	# Shrink the slot first, so a full loadout stays compact.
	var shrink: float = clampf(1.0 - float(count - 5) * 0.045, 0.7, 1.0)
	_slot_px = maxf(slot_size * shrink, SLOT_MIN)

	# The radius the chord needs for the slots to clear each other. The diagonal
	# is used, not the width: a rotated box's corners are what collide.
	var diagonal: float = _slot_px * SLOT_GAP
	var needed: float = diagonal * 0.5 / sin(PI / float(count))
	_radius_px = clampf(needed, wheel_radius, RADIUS_MAX)

	# Fit the whole ring on screen: the outermost slot has to stay inside, with
	# room for the title above it.
	var margin: float = _slot_px * 0.5 + 30.0
	var room_x: float = viewport_size.x * 0.5 - margin
	var room_y: float = viewport_size.y * 0.5 - margin - CENTRE_DROP
	var room: float = maxf(minf(room_x, room_y), 40.0)
	if _radius_px > room:
		# Shrink the ring to fit, and the slot with it, so the gaps stay open.
		var k: float = room / _radius_px
		_radius_px = room
		_slot_px = maxf(_slot_px * k, SLOT_MIN * 0.85)


func close_wheel(apply: bool) -> void:
	if not _open:
		return
	if apply and _weapon != null:
		_weapon.select_index(_selected)
	_open = false
	visible = false
	_clear_slots()


func _clear_slots() -> void:
	for slot in _slots:
		if is_instance_valid(slot):
			slot.queue_free()
	_slots.clear()


func _make_slot(type: int, selected: bool) -> Control:
	# Everything inside the slot is sized from _slot_px, so a smaller box gets
	# smaller text instead of spilling its name over its neighbours.
	var k: float = _slot_px / 104.0

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(_slot_px, _slot_px)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.07, 0.94)
	style.border_color = Color(0.95, 0.86, 0.5, 1.0) if selected else Color(0.45, 0.52, 0.35, 0.9)
	style.set_border_width_all(3 if selected else 2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(5.0 * k)
	panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", maxi(int(round(2.0 * k)), 1))
	panel.add_child(vbox)

	var name_label := Label.new()
	name_label.text = String(PlayerWeaponScript.WEAPON_NAMES[type])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_override("font", GameUITheme.FONT_HEAD)
	name_label.add_theme_font_size_override("font_size", maxi(int(round(12.0 * k)), 10))
	name_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.78))
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	name_label.add_theme_constant_override("outline_size", 4)
	vbox.add_child(name_label)

	var icon := TextureRect.new()
	icon.texture = _weapon_icon(type)
	icon.custom_minimum_size = Vector2(0, 42.0 * k)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(icon)

	var stats := Label.new()
	stats.text = _stat_lines(type)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)
	stats.add_theme_font_size_override("font_size", maxi(int(round(10.0 * k)), 9))
	stats.add_theme_color_override("font_color", Color(0.72, 0.78, 0.66))
	stats.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	stats.add_theme_constant_override("outline_size", 3)
	vbox.add_child(stats)

	return panel


## The icon for each slot: the gun's own drawing, the same art the player
## carries. A weapon with no drawing of its own gets nothing rather than a
## stand-in, so every slot shows real art or clearly none.
func _weapon_icon(type: int) -> Texture2D:
	var gun := "rifle"
	match type:
		PlayerWeaponScript.Type.SHOTGUN:
			gun = "shotgun"
		PlayerWeaponScript.Type.ROCKET, PlayerWeaponScript.Type.GRENADE:
			gun = "rocket"
		PlayerWeaponScript.Type.PISTOL:
			gun = "pistol"
		PlayerWeaponScript.Type.SMG:
			gun = "smg"
		PlayerWeaponScript.Type.SNIPER:
			gun = "sniper"
		PlayerWeaponScript.Type.REVOLVER:
			gun = "revolver"
		PlayerWeaponScript.Type.FLAMETHROWER:
			gun = "flame"
	var path := "res://assets/weapons/%s_right.png" % gun
	if gun == "flame":
		path = "res://assets/weapons/flame_thrower.png"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## The stats shown on each slot, so the trade-offs are visible.
func _stat_lines(type: int) -> String:
	var lines: Array[String] = []
	lines.append("DMG %d" % int(PlayerWeaponScript.BASE_DAMAGE[type]))
	var reach: float = PlayerWeaponScript.WEAPON_RANGE[type]
	lines.append("RANGE %s" % ("∞" if reach < 0.0 else str(int(reach))))
	var rate: float = PlayerWeaponScript.FIRE_RATES[type]
	lines.append("%.1f/s" % (1.0 / maxf(rate, 0.001)))
	match type:
		PlayerWeaponScript.Type.SHOTGUN:
			lines.append("9 PELLETS")
		PlayerWeaponScript.Type.ROCKET:
			lines.append("SPLASH")
		PlayerWeaponScript.Type.FLAMETHROWER:
			lines.append("BURNS")
		PlayerWeaponScript.Type.RIFLE:
			lines.append("PRECISE")
		PlayerWeaponScript.Type.PISTOL:
			lines.append("BOUNCES")
		PlayerWeaponScript.Type.SMG:
			lines.append("SPRAY")
		PlayerWeaponScript.Type.SNIPER:
			lines.append("PIERCES")
		PlayerWeaponScript.Type.REVOLVER:
			lines.append("RICHOCHET")
		PlayerWeaponScript.Type.GRENADE:
			lines.append("BLAST")
	return "\n".join(lines)


func _bind() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_weapon = _player.get_node_or_null("PlayerWeapon")


func _highlight() -> void:
	for i in _slots.size():
		if not is_instance_valid(_slots[i]):
			continue
		_slots[i].modulate = Color(1.2, 1.2, 1.05) if i == _selected else Color(0.72, 0.72, 0.72)


func _process(_delta: float) -> void:
	if not _open:
		return
	var owned: Array = _weapon.owned if _weapon != null else []
	if owned.is_empty():
		close_wheel(false)
		return

	# A stick or d-pad picks the slot in that direction. The aim stick is read
	# too, so a pad can point with either. The dead zone is wide, so a resting
	# stick never steals the pick from the gun already in hand.
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var aim := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if aim.length() > 0.55:
		dir = aim
	if dir.length() > 0.45:
		var picked := _slot_in_direction(dir, owned.size())
		if picked != _selected:
			_selected = picked
			_highlight()

	# Letting go of the button is what commits the pick.
	if Input.is_action_just_released("weapon_swap"):
		close_wheel(true)
		return
	# A tap of the accept button does the same, for anyone on a pad.
	if Input.is_action_just_pressed("ui_accept"):
		close_wheel(true)
		return
	# Escape backs out without switching.
	if Input.is_action_just_pressed("pause_game"):
		close_wheel(false)
		return


## Which slot lies most in the direction the stick is pointing.
func _slot_in_direction(dir: Vector2, count: int) -> int:
	if count <= 1:
		return 0
	var best := 0
	var best_dot := -2.0
	var d := dir.normalized()
	for i in count:
		var dot := _slot_dir(i, count).dot(d)
		if dot > best_dot:
			best_dot = dot
			best = i
	return best
