extends CanvasLayer

@onready var health_bar: ProgressBar = $MarginContainer/StatsPanel/VBoxContainer/HealthBar
@onready var health_label: Label = $MarginContainer/StatsPanel/VBoxContainer/HealthLabel
@onready var xp_bar: ProgressBar = $MarginContainer/StatsPanel/VBoxContainer/XPBar
@onready var xp_label: Label = $MarginContainer/StatsPanel/VBoxContainer/XPLabel
@onready var weapon_label: Label = $MarginContainer/StatsPanel/VBoxContainer/WeaponLabel
@onready var timer_label: Label = $TimerPanel/TimerVBox/TimerLabel
@onready var graves_label: Label = $TimerPanel/TimerVBox/GravesLabel
@onready var level_up_panel: PanelContainer = $LevelUpPanel
@onready var damage_vignette: ColorRect = $DamageVignette
@onready var game_over_panel: PanelContainer = $GameOverPanel
@onready var game_over_label: Label = $GameOverPanel/MarginContainer/GameOverLabel


var _pending_level_ups: int = 0
var _player: Node
var _player_stats: Node
var _player_health: Node
var _player_xp: Node
var _game_ended: bool = false


func _ready() -> void:
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameUITheme.apply_to_tree(self)
	game_over_panel.visible = false
	level_up_panel.upgrade_chosen.connect(_on_upgrade_chosen)
	call_deferred("_bind_player")
	call_deferred("_bind_mission_timer")


func _bind_mission_timer() -> void:
	var timer := get_tree().get_first_node_in_group("mission_timer")
	if timer == null:
		return
	timer.time_updated.connect(_on_time_updated)
	timer.mission_completed.connect(_on_mission_completed)


func _on_time_updated(elapsed_seconds: float, spawners_remaining: int) -> void:
	timer_label.text = LeaderboardManager.format_time(elapsed_seconds)
	graves_label.text = "Graves: %d" % spawners_remaining
	timer_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return

	_player_health = _player.get_node("Health")
	health_bar.bind_to_health(_player_health)
	_player_health.health_changed.connect(_on_health_changed)
	_player_health.died.connect(_on_player_died)
	_on_health_changed(_player_health.current_health, _player_health.max_health)

	if _player.has_node("PlayerXP"):
		_player_xp = _player.get_node("PlayerXP")
		_player_xp.xp_changed.connect(_on_xp_changed)
		_player_xp.leveled_up.connect(_on_leveled_up)
		_on_xp_changed(_player_xp.current_xp, _player_xp.xp_to_next, _player_xp.level)

	if _player.has_node("PlayerStats"):
		_player_stats = _player.get_node("PlayerStats")

	if _player.has_node("PlayerWeapon"):
		var weapon: Node = _player.get_node("PlayerWeapon")
		weapon.weapon_changed.connect(_on_weapon_changed)
		_on_weapon_changed(weapon.get_weapon_name())


func _on_health_changed(current: int, maximum: int) -> void:
	health_label.text = "HP %d / %d" % [current, maximum]


func _on_xp_changed(current: int, needed: int, level: int) -> void:
	xp_bar.max_value = needed
	xp_bar.value = current
	xp_label.text = "Lv %d  XP %d / %d" % [level, current, needed]


func _on_leveled_up(new_level: int) -> void:
	FXManager.play_sound(&"xp_pickup", 2.0, 1.4)
	FXManager.screen_shake(2.0, 0.12)
	_pending_level_ups += 1
	if not level_up_panel.visible:
		_open_level_up_panel(new_level)


func _open_level_up_panel(level: int) -> void:
	if _player_stats == null:
		_pending_level_ups = maxi(_pending_level_ups - 1, 0)
		if _pending_level_ups <= 0:
			get_tree().paused = false
		return
	get_tree().paused = true
	level_up_panel.show_choices(level, _player_stats.roll_upgrade_choices())


func _on_upgrade_chosen(upgrade_id: String) -> void:
	if _player_stats != null and _player_health != null:
		_player_stats.apply_upgrade(upgrade_id, _player_health)
	_pending_level_ups = maxi(_pending_level_ups - 1, 0)
	if _pending_level_ups > 0 and _player_xp != null:
		_open_level_up_panel(_player_xp.level)
	else:
		get_tree().paused = false


func _on_weapon_changed(weapon_name: String) -> void:
	weapon_label.text = "Weapon: %s" % weapon_name


func flash_damage() -> void:
	if damage_vignette.has_method("flash"):
		damage_vignette.flash()


func _on_player_died() -> void:
	_show_end_screen("Game Over\nPress A or Enter to restart")


func _on_mission_completed() -> void:
	var timer := get_tree().get_first_node_in_group("mission_timer")
	var elapsed: float = timer.get_elapsed_time() if timer != null and timer.has_method("get_elapsed_time") else 0.0
	LeaderboardManager.submit_run("Samuel", elapsed, true)
	var time_text := LeaderboardManager.format_time(elapsed)
	_show_end_screen("Mission Complete!\nTime: %s\nPress A or Enter to restart" % time_text)


func _show_end_screen(message: String) -> void:
	if _game_ended:
		return
	_game_ended = true
	game_over_label.text = message
	game_over_panel.visible = true
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if level_up_panel.visible:
		if level_up_panel.handle_ui_input(event):
			return
		return

	if not game_over_panel.visible:
		return

	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_R):
		get_tree().paused = false
		get_tree().reload_current_scene()
		get_viewport().set_input_as_handled()
