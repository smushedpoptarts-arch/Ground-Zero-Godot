extends Control

const GAME_SCENE := "res://scenes/main.tscn"
## Survival runs in the same scene; the mode is a flag on the run.
const MODE_CAMPAIGN := 0
const MODE_SURVIVAL := 1
const MAIN_MUSIC := "menu"

@onready var start_button: Button = $MenuButtons/StartButton
@onready var survival_button: Button = $MenuButtons/SurvivalButton
## The shop. Built in code and added to the button column, so the scene keeps
## its own layout and nothing else moves.
var supply_button: Button
var supply_panel: Control
## Brought up when a mode is chosen. Built in code, so the scene's own layout
## stays put.
var loadout_panel: Control
## Which mode the loadout screen is about to launch. -1 while nothing is
## pending, which is what BACK leaves it at.
var _pending_mode: int = -1
@onready var settings_button: Button = $MenuButtons/SettingsButton
@onready var leaderboards_button: Button = $MenuButtons/LeaderboardsButton
@onready var credits_button: Button = $MenuButtons/CreditsButton
@onready var quit_button: Button = $MenuButtons/QuitButton
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var settings_list: VBoxContainer = $SettingsPanel/MarginContainer/VBoxContainer/SettingsList
@onready var leaderboards_panel: PanelContainer = $LeaderboardsPanel
@onready var credits_panel: PanelContainer = $CreditsPanel
@onready var leaderboard_list: Label = $LeaderboardsPanel/MarginContainer/VBoxContainer/LeaderboardList
@onready var backdrop: TextureRect = $Backdrop


func _ready() -> void:
	GameUITheme.apply_to_tree(self)
	_style_titles()

	start_button.pressed.connect(_on_start_pressed)
	survival_button.pressed.connect(_on_survival_pressed)
	_make_supply_button()
	_make_loadout_panel()
	settings_button.pressed.connect(_on_settings_pressed)
	leaderboards_button.pressed.connect(_on_leaderboards_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_list.closed.connect(_on_settings_back_pressed)

	# Hover and click sounds on every button, once, wherever they are.
	_wire_sounds(self)

	settings_panel.visible = false
	leaderboards_panel.visible = false
	credits_panel.visible = false

	# Headless layout audit: boots straight into a level so the city build can be
	# read back from the console. Never set in a normal run.
	if OS.get_environment("ED_AUDIT_LEVEL") != "":
		GameMode.mode = GameMode.CAMPAIGN
		RunCheckpoint.reset()
		var audit_level := int(OS.get_environment("ED_AUDIT_LEVEL"))
		if audit_level > 1:
			RunCheckpoint.set_checkpoint(audit_level)
			RunCheckpoint.arm_resume()
		# Deferred: changing the scene inside the menu's own _ready() detaches
		# this node while the engine is still finishing its child list.
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
		return

	start_button.grab_focus()
	MusicManager.play(MAIN_MUSIC)
	_animate_backdrop()


## The shop button and its panel, added after the menu's own buttons so it sits
## in the column without editing the scene.
func _make_supply_button() -> void:
	supply_button = Button.new()
	supply_button.text = "SUPPLY CACHE"
	supply_button.custom_minimum_size = survival_button.custom_minimum_size
	supply_button.add_theme_font_size_override("font_size",
		survival_button.get_theme_font_size("font_size"))
	var column := survival_button.get_parent()
	column.add_child(supply_button)
	# Straight under SURVIVAL, which is where a player looks for it.
	column.move_child(supply_button, survival_button.get_index() + 1)
	supply_button.pressed.connect(_on_supply_pressed)

	var panel_script = load("res://scripts/supply_cache_panel.gd")
	supply_panel = Control.new()
	supply_panel.set_script(panel_script)
	supply_panel.visible = false
	add_child(supply_panel)


func _on_supply_pressed() -> void:
	if supply_panel != null:
		supply_panel.visible = true
		supply_panel.call("_refresh")


## The loadout comes up on its own when a mode is chosen, so it needs no
## button of its own: pick SURVIVAL or START, kit out, then launch.
func _make_loadout_panel() -> void:
	loadout_panel = Control.new()
	loadout_panel.set_script(load("res://scripts/loadout_screen.gd"))
	loadout_panel.visible = false
	add_child(loadout_panel)
	loadout_panel.connect("closed", _launch_pending)
	loadout_panel.connect("cancelled", _on_loadout_closed)


## Choosing a mode opens the loadout instead of launching straight away.
func _open_loadout_for(mode: int) -> void:
	_pending_mode = mode
	if loadout_panel == null:
		_launch_pending()
		return
	loadout_panel.visible = true
	loadout_panel.call("_refresh")


func _on_loadout_closed() -> void:
	_pending_mode = -1


## START RUN in the loadout: the mode that was chosen is launched with the gun
## that was equipped.
func _launch_pending() -> void:
	var mode := _pending_mode
	_pending_mode = -1
	if loadout_panel != null:
		loadout_panel.visible = false
	GameMode.mode = mode
	RunCheckpoint.reset()
	MusicManager.play("game", 1.2)
	get_tree().change_scene_to_file(GAME_SCENE)


## Titles are Creepster, not the body font the theme hands every Label.
func _style_titles() -> void:
	for path in [
		"SettingsPanel/MarginContainer/VBoxContainer/TitleLabel",
		"LeaderboardsPanel/MarginContainer/VBoxContainer/TitleLabel",
		"CreditsPanel/MarginContainer/VBoxContainer/TitleLabel",
	]:
		var label := get_node_or_null(path) as Label
		if label == null:
			continue
		label.add_theme_font_override("font", GameUITheme.FONT_DISPLAY)


## The backdrop drifts very slowly, so the menu is never dead still.
func _animate_backdrop() -> void:
	var start_scale := backdrop.scale
	var tween := create_tween().set_loops()
	tween.tween_property(backdrop, "scale", start_scale * 1.04, 18.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(backdrop, "scale", start_scale, 18.0) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _wire_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			var button := child as Button
			button.mouse_entered.connect(func() -> void: SoundManager.play("ui_hover", -14.0))
			button.pressed.connect(func() -> void: SoundManager.play("ui_click", -8.0))
		_wire_sounds(child)


func _on_start_pressed() -> void:
	# Choosing a mode opens the loadout; START RUN there launches it.
	_open_loadout_for(MODE_CAMPAIGN)


func _on_survival_pressed() -> void:
	_open_loadout_for(MODE_SURVIVAL)


func _on_settings_pressed() -> void:
	_show_overlay(settings_panel)
	settings_list.focus_first()


func _on_leaderboards_pressed() -> void:
	_refresh_leaderboard_list()
	_show_overlay(leaderboards_panel)


func _on_credits_pressed() -> void:
	_show_overlay(credits_panel)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _refresh_leaderboard_list() -> void:
	var lines: Array = LeaderboardManager.get_display_lines()
	leaderboard_list.text = "\n".join(lines) if not lines.is_empty() else "No times yet."


func _show_overlay(panel: Control) -> void:
	_hide_overlays_only()
	panel.visible = true
	panel.modulate = Color(1, 1, 1, 0)
	panel.pivot_offset = panel.size * 0.5
	create_tween().tween_property(panel, "modulate", Color(1, 1, 1, 1), 0.15)


func _hide_overlays_only() -> void:
	settings_panel.visible = false
	leaderboards_panel.visible = false
	credits_panel.visible = false


func _hide_overlays() -> void:
	_hide_overlays_only()
	start_button.grab_focus()


func _on_settings_back_pressed() -> void:
	_hide_overlays()


func _on_leaderboards_back_pressed() -> void:
	_hide_overlays()


func _on_credits_back_pressed() -> void:
	_hide_overlays()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if settings_panel.visible or leaderboards_panel.visible or credits_panel.visible:
			_hide_overlays()
			get_viewport().set_input_as_handled()
