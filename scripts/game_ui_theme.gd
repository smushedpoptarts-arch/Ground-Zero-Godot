extends Node

## The game's whole look, in one place.
##
## Four faces, each with a job:
##   DISPLAY  Creepster      — titles, banners, "GAME OVER", the menu name
##   HEAD     Rubik Burned   — panel headers, weapon names, upgrade cards
##   NUMBERS  Jersey 25      — HP, XP, timer, damage figures (reads at speed)
##   BODY     Oswald         — buttons, settings, anything you have to read
##
## Colours are the game's own: near-black panels, emerald borders, a bone
## white for text and a toxic green for anything that has gone UP.

const StyleBoxFancyScript = preload("res://addons/StyleboxFancy/StyleBoxFancy.gd")
const StyleBorderScript = preload("res://addons/StyleboxFancy/StyleBorder.gd")

const UI_FONT := preload("res://fonts/LuckiestGuy-Regular.ttf")
const MONO_FONT := preload("res://fonts/Jersey25-Regular.ttf")

## The faces the game is built on. UI_FONT stays as the body face.
const FONT_DISPLAY := preload("res://fonts/Creepster-Regular.ttf")
const FONT_HEAD := preload("res://fonts/RubikBurned-Regular.ttf")
const FONT_NUMBERS := preload("res://fonts/Jersey25-Regular.ttf")

## Palette. Every UI colour in the game comes from here.
const C_BG := Color(0.035, 0.05, 0.04, 0.93)
const C_BG_DEEP := Color(0.02, 0.03, 0.025, 0.97)
const C_BORDER := Color(0.20, 0.52, 0.30, 0.95)
const C_BORDER_HOT := Color(0.42, 0.86, 0.48, 1.0)
const C_TEXT := Color(0.93, 0.95, 0.88)
const C_TEXT_DIM := Color(0.62, 0.70, 0.60)
const C_GOLD := Color(0.96, 0.82, 0.38)
const C_EMERALD := Color(0.30, 0.90, 0.48)
const C_DANGER := Color(0.90, 0.26, 0.22)
const C_BUTTON := Color(0.06, 0.10, 0.07, 0.94)
const C_BUTTON_HOT := Color(0.12, 0.24, 0.14, 0.98)

var _theme: Theme


func get_theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


func apply_to_tree(root: Node) -> void:
	var theme := get_theme()
	_apply_recursive(root, theme)


func _apply_recursive(node: Node, theme: Theme) -> void:
	if (node is Control or node is CanvasItem) and node.theme == null:
		node.theme = theme
	for child in node.get_children():
		_apply_recursive(child, theme)


func make_panel_style(
	bg_color: Color = C_BG,
	radius: int = 10,
	border_color: Color = C_BORDER,
	border_width: int = 2
) -> StyleBoxFancy:
	return _make_box(bg_color, radius, border_color, border_width, 14)


func make_button_style(
	bg_color: Color = C_BUTTON,
	radius: int = 8,
	border_color: Color = C_BORDER,
	border_width: int = 2
) -> StyleBoxFancy:
	return _make_box(bg_color, radius, border_color, border_width, 10)


func make_bar_background(radius: int = 6) -> StyleBoxFancy:
	return _make_box(C_BG_DEEP, radius, Color(0.14, 0.30, 0.18, 0.9), 1, 2)


func make_bar_fill(color: Color, radius: int = 6) -> StyleBoxFancy:
	return _make_box(color, radius, color.lightened(0.25), 1, 1)


func _make_box(
	bg_color: Color,
	radius: int,
	border_color: Color,
	border_width: int,
	content_margin: int
) -> StyleBoxFancy:
	# StyleBoxFancy draws a single fill colour and a list of borders, which is
	# why this is not the usual StyleBoxFlat: the panels need a rounded edge
	# plus a glowing rim, and Fancy does both in one box.
	var box = StyleBoxFancyScript.new()
	box.color = bg_color
	box.draw_center = true
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.content_margin_left = content_margin
	box.content_margin_right = content_margin
	box.content_margin_top = content_margin
	box.content_margin_bottom = content_margin

	var border = StyleBorderScript.new()
	border.color = border_color
	border.width_left = border_width
	border.width_top = border_width
	border.width_right = border_width
	border.width_bottom = border_width
	box.borders.append(border)
	return box


# ---------------------------------------------------------------------- theme

func _build_theme() -> Theme:
	var theme := Theme.new()

	# --- fonts on every type that draws text
	theme.set_font("font", "Label", UI_FONT)
	theme.set_font("font", "Button", UI_FONT)
	theme.set_font("font", "LineEdit", UI_FONT)
	theme.set_font("font", "CheckButton", UI_FONT)
	theme.set_font("font", "CheckBox", UI_FONT)

	# --- panels
	var panel := make_panel_style(C_BG)
	theme.set_stylebox("panel", "PanelContainer", panel)

	# --- buttons: dark plate, emerald edge, lights up under the cursor
	theme.set_stylebox("normal", "Button", make_button_style(C_BUTTON, 8, C_BORDER, 2))
	theme.set_stylebox("hover", "Button", make_button_style(C_BUTTON_HOT, 8, C_BORDER_HOT, 2))
	theme.set_stylebox("pressed", "Button", make_button_style(Color(0.03, 0.06, 0.04, 1.0), 8, C_EMERALD, 2))
	theme.set_stylebox("focus", "Button", make_button_style(C_BUTTON_HOT, 8, C_GOLD, 2))
	theme.set_stylebox("disabled", "Button", make_button_style(Color(0.05, 0.06, 0.05, 0.6), 8, Color(0.18, 0.24, 0.18, 0.6), 1))
	theme.set_stylebox("flat", "Button", StyleBoxEmpty.new())

	theme.set_color("font_color", "Button", C_TEXT)
	theme.set_color("font_hover_color", "Button", Color(1.0, 1.0, 0.94))
	theme.set_color("font_pressed_color", "Button", C_EMERALD)
	theme.set_color("font_focus_color", "Button", C_GOLD)
	theme.set_color("font_disabled_color", "Button", Color(0.45, 0.48, 0.42))
	theme.set_font_size("font_size", "Button", 19)

	# --- labels
	theme.set_color("font_color", "Label", C_TEXT)
	theme.set_color("font_outline_color", "Label", Color(0, 0, 0, 1))
	theme.set_constant("outline_size", "Label", 4)
	theme.set_font_size("font_size", "Label", 16)

	# --- progress bars
	theme.set_stylebox("background", "ProgressBar", make_bar_background())
	theme.set_stylebox("fill", "ProgressBar", make_bar_fill(C_EMERALD))
	theme.set_color("font_color", "ProgressBar", C_TEXT)
	theme.set_font("font", "ProgressBar", FONT_NUMBERS)
	theme.set_font_size("font_size", "ProgressBar", 16)

	# --- sliders: thin emerald rail, bright grabber
	var slider_rail := make_bar_background(3)
	theme.set_stylebox("slider", "HSlider", slider_rail)
	theme.set_stylebox("grabber_area", "HSlider", make_bar_fill(C_BORDER_HOT, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", make_bar_fill(C_EMERALD, 3))

	# --- toggles
	theme.set_color("font_color", "CheckButton", C_TEXT)
	theme.set_color("font_hover_color", "CheckButton", Color(1, 1, 0.95))
	theme.set_font_size("font_size", "CheckButton", 18)
	theme.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	theme.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	theme.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())

	# --- scrollbars, so a long settings list still looks like the game
	theme.set_stylebox("scroll", "VScrollBar", make_bar_background(3))
	theme.set_stylebox("grabber", "VScrollBar", make_bar_fill(Color(0.22, 0.42, 0.26), 3))
	theme.set_stylebox("grabber_highlight", "VScrollBar", make_bar_fill(C_BORDER, 3))

	return theme


# ------------------------------------------------------- named text styles

## Creepster, outlined and big: titles, banners, the menu name, GAME OVER.
func display_label(text: String, size: int = 40, color: Color = C_GOLD) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT_DISPLAY)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", maxi(int(size * 0.18), 4))
	return label


## Rubik Burned: panel headers, card titles, weapon names.
func head_label(text: String, size: int = 22, color: Color = C_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT_HEAD)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", maxi(int(size * 0.14), 3))
	return label


## Jersey 25: any number that has to be read while things are exploding.
func number_label(text: String, size: int = 22, color: Color = C_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT_NUMBERS)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", maxi(int(size * 0.14), 3))
	return label


## Oswald: body text, settings rows, anything long enough to actually read.
func body_label(text: String, size: int = 16, color: Color = C_TEXT_DIM) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", UI_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 3)
	return label
