extends VBoxContainer

## One list of settings, used by the main menu AND the pause screen.
##
## It reads every value from Settings and writes every change straight back,
## so the two screens can never disagree. Built entirely in code so there is
## no scene to keep in sync: add a row here and it appears in both menus.

signal closed
signal reset_requested

## Called after any value changes, so a menu can refresh anything it shows.
signal value_changed(key: String, value: Variant)

var _rows: Array[Control] = []


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	build()


func build() -> void:
	for child in get_children():
		child.queue_free()
	_rows.clear()

	_add_header("AUDIO")
	_add_slider("Master volume", "master_volume", 0.0, 1.0, 0.01, _as_percent)
	_add_slider("Music", "music_volume", 0.0, 1.0, 0.01, _as_percent)
	_add_slider("Sound effects", "sfx_volume", 0.0, 1.0, 0.01, _as_percent)

	_add_header("DISPLAY")
	_add_toggle("Fullscreen", "fullscreen")
	_add_toggle("Show FPS", "show_fps")

	_add_header("CONTROLS")
	_add_slider("Mouse sensitivity", "mouse_sensitivity", 0.1, 3.0, 0.05, _as_multiplier)
	_add_slider("Gamepad aim sensitivity", "gamepad_sensitivity", 0.1, 3.0, 0.05, _as_multiplier)
	_add_slider("Gamepad dead zone", "gamepad_deadzone", 0.0, 0.9, 0.01, _as_percent)

	_add_header("GAME FEEL")
	_add_toggle("Screen shake", "screen_shake")
	_add_toggle("Hit stop", "hit_stop")

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	add_child(buttons)

	var reset := Button.new()
	reset.text = "RESET DEFAULTS"
	reset.custom_minimum_size = Vector2(0, 40)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.add_theme_font_size_override("font_size", 15)
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)

	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(0, 40)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_theme_font_size_override("font_size", 15)
	back.pressed.connect(_on_back)
	buttons.add_child(back)


# ------------------------------------------------------------------- builders

func _add_header(text: String) -> void:
	if not _rows.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 4)
		add_child(gap)
		_rows.append(gap)
	var label := GameUITheme.head_label(text, 18, GameUITheme.C_EMERALD)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(label)
	_rows.append(label)


## A labelled slider with a live value read-out on the right.
func _add_slider(
	label_text: String,
	key: String,
	min_value: float,
	max_value: float,
	step: float,
	fmt: Callable
) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)

	var name_label := GameUITheme.body_label(label_text, 16, GameUITheme.C_TEXT)
	name_label.custom_minimum_size = Vector2(220, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.custom_minimum_size = Vector2(160, 24)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value = float(Settings.get_value(key))
	row.add_child(slider)

	var value_label := GameUITheme.number_label(fmt.call(slider.value), 18, GameUITheme.C_TEXT)
	value_label.custom_minimum_size = Vector2(64, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value_label)

	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = fmt.call(value)
		Settings.set_value(key, value)
		value_changed.emit(key, value)
	)
	_rows.append(row)


## A labelled on/off switch.
func _add_toggle(label_text: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)

	var name_label := GameUITheme.body_label(label_text, 16, GameUITheme.C_TEXT)
	name_label.custom_minimum_size = Vector2(220, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)

	var toggle := CheckButton.new()
	toggle.text = "ON" if bool(Settings.get_value(key)) else "OFF"
	toggle.button_pressed = bool(Settings.get_value(key))
	toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle.toggled.connect(func(on: bool) -> void:
		toggle.text = "ON" if on else "OFF"
		Settings.set_value(key, on)
		value_changed.emit(key, on)
	)
	row.add_child(toggle)
	_rows.append(row)


# ------------------------------------------------------------------- handlers

func _on_reset() -> void:
	Settings.reset_to_defaults()
	build()
	reset_requested.emit()
	value_changed.emit("*", null)


func _on_back() -> void:
	closed.emit()


## 0.80
func _as_percent(value: float) -> String:
	return "%d%%" % int(round(value * 100.0))


## 1.25x
func _as_multiplier(value: float) -> String:
	return "%.2fx" % value


## Give focus to the first interactive control, for gamepad users.
func focus_first() -> void:
	for child in get_children():
		if child is Button:
			(child as Button).grab_focus()
			return
		if child is HBoxContainer:
			for inner in child.get_children():
				if inner is Slider or inner is Button:
					(inner as Control).grab_focus()
					return
