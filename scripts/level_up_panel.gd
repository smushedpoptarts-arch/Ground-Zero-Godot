extends PanelContainer

signal upgrade_chosen(upgrade_id: String)

@onready var title_label: Label = $MarginContainer/VBoxContainer/TitleLabel
@onready var option_a: Button = $MarginContainer/VBoxContainer/OptionA
@onready var option_b: Button = $MarginContainer/VBoxContainer/OptionB
@onready var option_c: Button = $MarginContainer/VBoxContainer/OptionC

var _choices: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _focused_index: int = 0
## Which slot of the CURRENT draft has been taken. -1 means none yet.
var _chosen_index: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_buttons = [option_a, option_b, option_c]
	option_a.pressed.connect(_choose.bind(0))
	option_b.pressed.connect(_choose.bind(1))
	option_c.pressed.connect(_choose.bind(2))
	option_a.focus_mode = Control.FOCUS_ALL
	option_b.focus_mode = Control.FOCUS_ALL
	option_c.focus_mode = Control.FOCUS_ALL
	option_a.focus_neighbor_bottom = option_b.get_path()
	option_b.focus_neighbor_top = option_a.get_path()
	option_b.focus_neighbor_bottom = option_c.get_path()
	option_c.focus_neighbor_top = option_b.get_path()


func show_choices(level: int, choices: Array[Dictionary]) -> void:
	_choices = choices
	_focused_index = 0
	_chosen_index = -1
	title_label.text = "Level %d — Choose an upgrade\n[D-pad] move   [A] confirm" % level
	for i in _buttons.size():
		if i < choices.size():
			_buttons[i].visible = true
			_buttons[i].text = "%d) %s\n%s" % [i + 1, choices[i]["label"], choices[i]["detail"]]
			_buttons[i].modulate = Color(1, 1, 1)
		else:
			_buttons[i].visible = false
	visible = true
	call_deferred("_focus_first_visible")


func hide_panel() -> void:
	visible = false
	_choices.clear()
	_focused_index = 0


func choose_index(index: int) -> void:
	_choose(index)


## True for an analogue stick direction. The ui_up/ui_down actions carry both
## the d-pad and the left stick axes, and a stick still held from moving when
## the draft opens would otherwise walk the focus and pick the wrong card.
## The panel takes the d-pad, the keys and the A button; it ignores the stick.
func _is_stick(event: InputEvent) -> bool:
	return event is InputEventJoypadMotion


func handle_ui_input(event: InputEvent) -> bool:
	if not visible:
		return false

	if _is_stick(event):
		# Swallow it so it cannot fall through to anything else, but move nothing.
		get_viewport().set_input_as_handled()
		return true

	if event.is_action_pressed("ui_up"):
		_move_focus(-1)
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("ui_down"):
		_move_focus(1)
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("ui_accept"):
		choose_index(_focused_index)
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				choose_index(0)
				get_viewport().set_input_as_handled()
				return true
			KEY_2:
				choose_index(1)
				get_viewport().set_input_as_handled()
				return true
			KEY_3:
				choose_index(2)
				get_viewport().set_input_as_handled()
				return true
	return false


func _focus_first_visible() -> void:
	for i in _buttons.size():
		if _buttons[i].visible:
			_focused_index = i
			_buttons[i].grab_focus()
			_highlight_focus()
			return


func _move_focus(direction: int) -> void:
	if _choices.is_empty():
		return
	var count := _choices.size()
	_focused_index = (_focused_index + direction) % count
	if _focused_index < 0:
		_focused_index += count
	_buttons[_focused_index].grab_focus()
	_highlight_focus()


func _highlight_focus() -> void:
	for i in _buttons.size():
		if not _buttons[i].visible:
			continue
		if i == _focused_index:
			_buttons[i].modulate = Color(1.15, 1.15, 0.85)
		else:
			_buttons[i].modulate = Color(0.82, 0.82, 0.82)


func _choose(index: int) -> void:
	if index < 0 or index >= _choices.size():
		return
	# One press must give ONE card. The keyboard path (_unhandled_input) and the
	# button's own `pressed` signal can both fire for a single key press, which
	# spent the card on one choice and then silently ignored the second.
	# Guard the frame so a double delivery cannot happen.
	# Keyed on the draft itself, not on wall-clock time: a fast test or a fast
	# player clicking the next card immediately must not be swallowed. A fresh
	# show_choices() is a fresh draft, and only that draft can be chosen once.
	if index == _chosen_index:
		return
	_chosen_index = index
	var chosen: String = _choices[index]["id"]
	upgrade_chosen.emit(chosen)
	hide_panel()
