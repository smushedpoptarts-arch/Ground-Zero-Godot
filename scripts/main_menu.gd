extends Control

const GAME_SCENE := "res://scenes/main.tscn"

@onready var start_button: Button = $MenuButtons/StartButton
@onready var settings_button: Button = $MenuButtons/SettingsButton
@onready var leaderboards_button: Button = $MenuButtons/LeaderboardsButton
@onready var credits_button: Button = $CreditsButton
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var leaderboards_panel: PanelContainer = $LeaderboardsPanel
@onready var credits_panel: PanelContainer = $CreditsPanel
@onready var leaderboard_list: Label = $LeaderboardsPanel/MarginContainer/VBoxContainer/LeaderboardList


func _ready() -> void:
	GameUITheme.apply_to_tree(self)
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	leaderboards_button.pressed.connect(_on_leaderboards_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	settings_panel.visible = false
	leaderboards_panel.visible = false
	credits_panel.visible = false
	start_button.grab_focus()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_settings_pressed() -> void:
	_show_overlay(settings_panel)


func _on_leaderboards_pressed() -> void:
	_refresh_leaderboard_list()
	_show_overlay(leaderboards_panel)


func _on_credits_pressed() -> void:
	_show_overlay(credits_panel)


func _refresh_leaderboard_list() -> void:
	leaderboard_list.text = "\n".join(LeaderboardManager.get_display_lines())


func _show_overlay(panel: Control) -> void:
	settings_panel.visible = false
	leaderboards_panel.visible = false
	credits_panel.visible = false
	panel.visible = true


func _hide_overlays() -> void:
	settings_panel.visible = false
	leaderboards_panel.visible = false
	credits_panel.visible = false
	start_button.grab_focus()


func _on_settings_back_pressed() -> void:
	_hide_overlays()


func _on_leaderboards_back_pressed() -> void:
	_hide_overlays()


func _on_credits_back_pressed() -> void:
	_hide_overlays()
