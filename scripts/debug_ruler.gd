extends Control

## Debug ruler down the left edge of the screen, so distances on screen can be
## read off directly. Every major tick is labelled in pixels.

@export var tick_spacing: float = 25.0
@export var major_every: int = 4
@export var ruler_width: float = 150.0
@export var line_color: Color = Color(1.0, 1.0, 1.0, 0.75)
@export var text_color: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var font_size: int = 10


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_LEFT_WIDE)
	offset_left = 0.0
	offset_right = ruler_width
	offset_top = 0.0
	offset_bottom = 0.0


func _process(_delta: float) -> void:
	queue_redraw()


## Crosshair over the player plus a live readout of the player's map
## coordinates, so any spot can be named exactly.
func _draw() -> void:
	_draw_ruler()
	_draw_coords()


func _draw_coords() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var font := ThemeDB.fallback_font
	var pos := player.global_position
	var text := "X %d   Y %d" % [int(pos.x), int(pos.y)]
	draw_string(
		font,
		Vector2(size.x + 8.0, 14.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size + 2,
		text_color
	)


func _draw_ruler() -> void:
	var height := size.y
	var font := ThemeDB.fallback_font
	var x := size.x

	# Backing strip so the numbers stay readable over any background.
	draw_rect(Rect2(0.0, 0.0, x, height), Color(0.0, 0.0, 0.0, 0.3))

	var index := 0
	var y := 0.0
	while y <= height:
		var is_major := index % major_every == 0
		var tick_len := x * 0.55 if is_major else x * 0.28
		draw_line(Vector2(x - tick_len, y), Vector2(x, y), line_color, 1.0)

		if is_major:
			var label := "%d" % int(y)
			draw_string(
				font,
				Vector2(x + 6.0, y + font_size * 0.35),
				label,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				font_size,
				text_color
			)

		index += 1
		y += tick_spacing

	# Right edge line, so the ruler reads as one strip.
	draw_line(Vector2(x - 0.5, 0.0), Vector2(x - 0.5, height), line_color, 1.0)
