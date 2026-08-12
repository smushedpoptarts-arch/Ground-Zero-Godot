extends Node

const StyleBoxFancyScript = preload("res://addons/StyleboxFancy/StyleBoxFancy.gd")
const StyleBorderScript = preload("res://addons/StyleboxFancy/StyleBorder.gd")

var _theme: Theme


func get_theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


func apply_to_tree(root: Node) -> void:
	var theme := get_theme()
	_apply_recursive(root, theme)


func make_panel_style(
	bg_color: Color,
	radius: int = 10,
	border_color: Color = Color(0.42, 0.58, 0.32, 0.95),
	border_width: int = 2
) -> StyleBoxFancy:
	return _make_box(bg_color, radius, border_color, border_width, 14)


func make_button_style(
	bg_color: Color,
	radius: int = 8,
	border_color: Color = Color(0.5, 0.68, 0.36, 0.9),
	border_width: int = 2
) -> StyleBoxFancy:
	return _make_box(bg_color, radius, border_color, border_width, 10)


func make_bar_background(radius: int = 6) -> StyleBoxFancy:
	return _make_box(Color(0.06, 0.1, 0.07, 0.92), radius, Color(0.28, 0.38, 0.22, 0.85), 1, 2)


func make_bar_fill(color: Color, radius: int = 6) -> StyleBoxFancy:
	return _make_box(color, radius, color.lightened(0.18), 1, 1)


func _build_theme() -> Theme:
	var theme := Theme.new()

	var panel := make_panel_style(Color(0.07, 0.12, 0.08, 0.94))
	theme.set_stylebox("panel", "PanelContainer", panel)

	var button_normal := make_button_style(Color(0.11, 0.18, 0.12, 0.96))
	var button_hover := make_button_style(Color(0.16, 0.26, 0.15, 0.98), 8, Color(0.62, 0.78, 0.38, 1.0))
	var button_pressed := make_button_style(Color(0.05, 0.09, 0.06, 1.0), 8, Color(0.34, 0.48, 0.24, 0.9))
	var button_focus := make_button_style(Color(0.14, 0.22, 0.13, 0.98), 8, Color(0.78, 0.9, 0.45, 1.0), 3)
	var button_disabled := make_button_style(Color(0.08, 0.12, 0.09, 0.55), 8, Color(0.22, 0.3, 0.2, 0.5), 1)
	button_disabled.color = Color(0.08, 0.12, 0.09, 0.55)

	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style: StyleBoxFancy = button_normal
		match style_name:
			"hover":
				style = button_hover
			"pressed":
				style = button_pressed
			"focus":
				style = button_focus
			"disabled":
				style = button_disabled
		theme.set_stylebox(style_name, "Button", style)

	theme.set_color("font_color", "Button", Color(0.93, 0.92, 0.78))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.98, 0.86))
	theme.set_color("font_pressed_color", "Button", Color(0.82, 0.88, 0.7))
	theme.set_color("font_focus_color", "Button", Color(1.0, 0.98, 0.88))
	theme.set_color("font_disabled_color", "Button", Color(0.55, 0.58, 0.5))
	theme.set_font_size("font_size", "Button", 18)

	theme.set_color("font_color", "Label", Color(0.92, 0.9, 0.78))
	theme.set_font_size("font_size", "Label", 14)

	var bar_bg := make_bar_background()
	var bar_fill := make_bar_fill(Color(0.35, 0.72, 0.28))
	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)

	return theme


func _make_box(
	bg_color: Color,
	radius: int,
	border_color: Color,
	border_width: int,
	_content_margin: int
) -> StyleBoxFancy:
	var box: StyleBoxFancy = StyleBoxFancyScript.new()
	box.color = bg_color
	box.set_corner_radius_all(radius)
	box.set_corner_curvature_all(1)

	if border_width > 0:
		var border: StyleBorder = StyleBorderScript.new()
		border.color = border_color
		border.width_left = border_width
		border.width_top = border_width
		border.width_right = border_width
		border.width_bottom = border_width
		box.borders = [border]

	box.shadow_enabled = true
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_blur = 6
	box.shadow_offset = Vector2(0, 2)
	return box


func _apply_recursive(node: Node, theme: Theme) -> void:
	if node is Control:
		node.theme = theme
	for child in node.get_children():
		_apply_recursive(child, theme)
