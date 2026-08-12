extends ProgressBar

const HealthScript = preload("res://scripts/health.gd")


func _ready() -> void:
	_apply_bar_styles(Color(0.2, 0.75, 0.3))


func bind_to_health(health: Node) -> void:
	max_value = health.max_health
	value = health.current_health
	health.health_changed.connect(_on_health_changed)
	_on_health_changed(health.current_health, health.max_health)


func _on_health_changed(current: int, maximum: int) -> void:
	max_value = maximum
	value = current
	_update_color(current, maximum)


func _update_color(current: int, maximum: int) -> void:
	var health_ratio := float(current) / float(maximum) if maximum > 0 else 0.0
	var fill_color := Color(0.2, 0.75, 0.3).lerp(Color(0.85, 0.2, 0.2), 1.0 - health_ratio)
	_apply_bar_styles(fill_color)


func _apply_bar_styles(fill_color: Color) -> void:
	add_theme_stylebox_override("fill", GameUITheme.make_bar_fill(fill_color))
	add_theme_stylebox_override("background", GameUITheme.make_bar_background())
