extends ProgressBar


func _ready() -> void:
	add_theme_stylebox_override("fill", GameUITheme.make_bar_fill(Color(0.45, 0.85, 0.25)))
	add_theme_stylebox_override("background", GameUITheme.make_bar_background())
