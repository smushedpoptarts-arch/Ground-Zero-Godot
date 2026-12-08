extends PanelContainer

## Split-flap (flip clock) timer. Each digit sits on its own flap and flips
## over when it changes, the way old airport and train-board clocks counted.

const FLIP_TIME := 0.16

var _digits: Array[Control] = []
var _values: Array[int] = []
var _labels: Array[Label] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Build the flaps for a string like "12:34".
func set_template(template: String) -> void:
	for child in get_children():
		child.queue_free()
	_digits.clear()
	_values.clear()
	_labels.clear()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)

	for i in template.length():
		var ch := template[i]
		if ch == ":":
			var colon := Label.new()
			colon.text = ":"
			colon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			colon.add_theme_font_size_override("font_size", 30)
			colon.add_theme_color_override("font_color", Color(0.95, 0.82, 0.45))
			colon.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
			colon.add_theme_constant_override("outline_size", 5)
			row.add_child(colon)
			continue

		var flap := _make_flap()
		row.add_child(flap)
		_digits.append(flap)
		_labels.append(flap.get_node("Center/Digit") as Label)
		_values.append(-1)


func _make_flap() -> Control:
	var flap := PanelContainer.new()
	flap.custom_minimum_size = Vector2(34, 46)

	# Dark card with a bright border, so each digit reads as a physical flap.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.07, 0.06, 0.96)
	style.border_color = Color(0.55, 0.62, 0.42, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 4
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	flap.add_theme_stylebox_override("panel", style)

	var center := CenterContainer.new()
	center.name = "Center"
	flap.add_child(center)

	var digit := Label.new()
	digit.name = "Digit"
	digit.text = "0"
	digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	digit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	digit.add_theme_font_size_override("font_size", 30)
	digit.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	digit.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	digit.add_theme_constant_override("outline_size", 6)
	center.add_child(digit)

	# The seam across the middle, like a real split-flap.
	var seam := ColorRect.new()
	seam.color = Color(0, 0, 0, 0.55)
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seam.set_anchors_preset(Control.PRESET_FULL_RECT)
	seam.offset_top = 22.0
	seam.offset_bottom = 23.0
	flap.add_child(seam)

	return flap


## Update to a new time string; digits that change flip over.
func set_time_text(text: String) -> void:
	var digit_index := 0
	for i in text.length():
		if text[i] == ":":
			continue
		if digit_index >= _labels.size():
			break
		var value := int(text[i])
		if value != _values[digit_index]:
			_flip(digit_index, value)
		digit_index += 1


func _flip(index: int, value: int) -> void:
	_values[index] = value
	var flap := _digits[index]
	var label := _labels[index]
	label.text = str(value)

	# Squash the flap on its vertical axis and back, which reads as a flip.
	flap.pivot_offset = flap.custom_minimum_size * 0.5
	var tween := create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(flap, "scale:y", 0.05, FLIP_TIME * 0.5)
	tween.tween_property(flap, "scale:y", 1.0, FLIP_TIME * 0.5)
