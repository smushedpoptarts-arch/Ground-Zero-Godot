extends CanvasLayer



@onready var health_bar: ProgressBar = $MarginContainer/StatsPanel/VBoxContainer/HealthBar

@onready var health_label: Label = $MarginContainer/StatsPanel/VBoxContainer/HealthLabel

@onready var xp_bar: ProgressBar = $MarginContainer/StatsPanel/VBoxContainer/XPBar

@onready var xp_label: Label = $MarginContainer/StatsPanel/VBoxContainer/XPLabel

@onready var weapon_label: Label = $MarginContainer/StatsPanel/VBoxContainer/WeaponLabel
## Rounds in the magazine. Built here so the scene keeps its own layout.
var ammo_label: Label

@onready var timer_label: PanelContainer = $TimerPanel/TimerVBox/TimerLabel

@onready var graves_label: Label = $TimerPanel/TimerVBox/GravesLabel

@onready var level_up_panel: PanelContainer = $LevelUpPanel

@onready var damage_vignette: ColorRect = $DamageVignette

@onready var game_over_panel: PanelContainer = $GameOverPanel

@onready var game_over_label: Label = $GameOverPanel/MarginContainer/GameOverVBox/GameOverLabel

@onready var game_over_detail: Label = $GameOverPanel/MarginContainer/GameOverVBox/GameOverDetail

@onready var game_over_resume: Button = $GameOverPanel/MarginContainer/GameOverVBox/ResumeButton

@onready var game_over_quit: Button = $GameOverPanel/MarginContainer/GameOverVBox/QuitButton





var _pending_level_ups: int = 0

var _paused: bool = false

var _pause_panel: Control

var _pause_buttons: Array[Button] = []

var _pause_settings_panel: Control

var _pause_settings_list: Control

var _player: Node

var _player_stats: Node

var _player_health: Node

var _player_xp: Node

var _game_ended: bool = false

var _between_levels: PanelContainer

var _between_title: Label

var _between_detail: Label

var _between_prompt: Label

var _fade: ColorRect

var _obj_panel: PanelContainer

var _obj_list: VBoxContainer

var _obj_rows: Dictionary = {}

var _obj_header: Label

## Endless run: different HUD, and no objective board to show.

var _survival: bool = false
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_fill: Panel
## The small tier read-out, under the clock in survival runs.
var _tier_label: Label
## How many frames _bind_survival has waited for SurvivalMode to exist.
var _bind_tries: int = 0





func _ready() -> void:

	add_to_group("hud")

	process_mode = Node.PROCESS_MODE_ALWAYS

	var gm := get_node_or_null("/root/GameMode")

	_survival = gm != null and gm.is_survival()

	GameUITheme.apply_to_tree(self)

	game_over_panel.visible = false

	_style_end_screen()

	timer_label.set_template("00:00")

	timer_label.set_time_text("00:00")

	level_up_panel.upgrade_chosen.connect(_on_upgrade_chosen)

	_build_pause_panel()

	_style_hud_labels()

	call_deferred("_bind_player")

	_build_fade_layer()

	if _survival:

		_setup_survival_hud()

		return

	call_deferred("_bind_mission_timer")

	_build_objective_panel()

	_build_between_panel()

	call_deferred("_bind_levels")

	call_deferred("_bind_objectives")





## SURVIVAL shows a different HUD: the clock is how long you have lived, and

## under it sits your kill count instead of a graveyard tally. There is no

## objective board and no "next level" card, because an endless run has neither.

func _setup_survival_hud() -> void:

	graves_label.text = "KILLS  0"

	timer_label.set_time_text("00:00")

	_build_tier_label()


	var survival := get_tree().get_first_node_in_group("survival_mode")


	if survival == null:

		# The HUD readies before LevelManager has created the survival node, so

		# its signals do not exist yet: bind on the next idle frame instead.

		_bind_survival.call_deferred()

	else:

		_bind_survival()

	_build_boss_bar()



## Connected once the survival node is really in the tree. SurvivalMode is

## created by LevelManager a frame after the HUD readies, so this is retried

## until it appears rather than silently binding nothing.

func _bind_survival() -> void:

	var survival := get_tree().get_first_node_in_group("survival_mode")

	if survival == null:

		# One more frame, a few times over, then give up quietly.

		if _bind_tries < 120:

			_bind_tries += 1

			_bind_survival.call_deferred()

		return

	if not survival.run_ended.is_connected(_on_survival_ended):

		survival.run_ended.connect(_on_survival_ended)

	if survival.has_signal("wave_started") and not survival.wave_started.is_connected(_on_survival_wave):

		survival.wave_started.connect(_on_survival_wave)

	if survival.has_signal("boss_arrived") and not survival.boss_arrived.is_connected(_on_boss_arrived):

		survival.boss_arrived.connect(_on_boss_arrived)

	if survival.has_signal("boss_killed") and not survival.boss_killed.is_connected(_on_boss_killed):

		survival.boss_killed.connect(_on_boss_killed)

	if survival.has_signal("boss_health_changed") and not survival.boss_health_changed.is_connected(_on_boss_health):

		survival.boss_health_changed.connect(_on_boss_health)

	if survival.has_signal("tier_started") and not survival.tier_started.is_connected(_on_survival_tier):

		survival.tier_started.connect(_on_survival_tier)






## The survival clock, driven by SurvivalMode rather than the mission timer.

func _tick_survival_clock() -> void:

	var survival := get_tree().get_first_node_in_group("survival_mode")

	if survival == null or not survival.running:

		return

	timer_label.set_time_text(LeaderboardManager.format_time(survival.elapsed))

	graves_label.text = "KILLS  %d" % survival.kills





## A small read-out under the clock: which 25-second difficulty tier the run
## is on. Built as its own label so it sits beside the existing KILLS line
## without touching the TimerPanel scene.
func _build_tier_label() -> void:
	_tier_label = Label.new()
	_tier_label.name = "TierLabel"
	_tier_label.text = "TIER 1"
	_tier_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tier_label.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)
	_tier_label.add_theme_font_size_override("font_size", 18)
	_tier_label.add_theme_color_override("font_color", GameUITheme.C_GOLD)
	_tier_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_tier_label.offset_left = 24.0
	_tier_label.offset_top = 96.0
	add_child(_tier_label)


## The boss bar: a name and a health strip, shown only while a boss is up.
func _build_boss_bar() -> void:
	_boss_panel = PanelContainer.new()
	_boss_panel.visible = false
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.offset_left = -260.0
	_boss_panel.offset_right = 260.0
	_boss_panel.offset_top = 168.0
	_boss_panel.offset_bottom = 236.0

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.05, 0.86)
	style.border_color = GameUITheme.C_DANGER
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	_boss_panel.add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_boss_name = Label.new()
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_font_override("font", GameUITheme.FONT_HEAD)
	_boss_name.add_theme_font_size_override("font_size", 22)
	_boss_name.add_theme_color_override("font_color", GameUITheme.C_DANGER)
	box.add_child(_boss_name)

	var bar_bg := Panel.new()
	bar_bg.custom_minimum_size = Vector2(0, 16)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.12, 0.10, 0.10, 1.0)
	bg_style.set_corner_radius_all(3)
	bar_bg.add_theme_stylebox_override("panel", bg_style)
	box.add_child(bar_bg)

	# The fill is a plain Panel, so it is built and parented before it is
	# anchored: FULL_RECT anchors plus scale.x would grow it from the middle,
	# while a left-anchored fill drains to the right the way a boss bar should.
	_boss_fill = Panel.new()
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = GameUITheme.C_DANGER
	fill_style.set_corner_radius_all(3)
	_boss_fill.add_theme_stylebox_override("panel", fill_style)
	bar_bg.add_child(_boss_fill)
	_boss_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_boss_fill.offset_left = 0.0
	_boss_fill.offset_right = 0.0
	_boss_fill.pivot_offset = Vector2.ZERO

	_boss_panel.add_child(box)
	add_child(_boss_panel)


func _on_boss_arrived(boss_name: String, colour: Color) -> void:

	_boss_name.text = boss_name
	_boss_name.add_theme_color_override("font_color", colour)
	_boss_panel.visible = true
	_boss_fill.scale.x = 1.0
	_flash_banner(boss_name.to_upper())


func _on_boss_killed(boss_name: String) -> void:

	_boss_panel.visible = false

	# The bar reads its colour off the name label, so put it back for the next
	# boss before the enrage tint from this one is still on it.
	if _boss_name != null:

		_boss_name.add_theme_color_override("font_color", GameUITheme.C_DANGER)

	_flash_banner("%s DOWN" % boss_name.to_upper())



## SurvivalMode reports the live boss's share of health every frame. The bar
## reads it from here rather than reaching into the survival node itself.
func _on_boss_health(share: float) -> void:

	if _boss_panel == null or not _boss_panel.visible:

		return

	_boss_fill.scale.x = clampf(share, 0.0, 1.0)



## A tier step is quieter than a wave: it is a beat of the clock, not an event.
func _on_survival_tier(tier: int) -> void:

	if _tier_label == null:

		return

	_tier_label.text = "TIER %d" % tier


## The boss bar follows the boss pool every frame while one is alive.
func _tick_boss_bar() -> void:
	if _boss_panel == null or not _boss_panel.visible:
		return
	var survival := get_tree().get_first_node_in_group("survival_mode")
	if survival == null:
		return
	var boss: Node = survival._boss
	if boss == null or not is_instance_valid(boss):
		_boss_panel.visible = false
		return
	var pool := boss.get_node_or_null("Health")
	if pool == null:
		return
	var share := float(pool.current_health) / maxf(float(pool.max_health), 1.0)

	_boss_fill.scale.x = clampf(share, 0.0, 1.0)
	if pool.has_method("is_enraged") and pool.is_enraged():
		_boss_name.add_theme_color_override("font_color", GameUITheme.C_DANGER)


func _on_survival_wave(wave: int) -> void:

	# A short banner on every wave change, so the escalation is felt.

	_flash_banner("WAVE %d" % wave)





func _on_survival_ended(seconds: float, wave: int, kills: int) -> void:

	game_over_panel.offset_left = -300.0

	game_over_panel.offset_right = 300.0

	_show_end_screen("YOU DIED\nSurvived %s  -  Wave %d  -  %d kills\n\n+%d XP banked in the Supply Cache" % [

		LeaderboardManager.format_time(seconds), wave, kills, _bank_run(wave)

	])





## A big centred word that fades out on its own.

func _flash_banner(text: String) -> void:

	var banner := Label.new()

	banner.text = text

	banner.add_theme_font_override("font", GameUITheme.FONT_DISPLAY)

	banner.add_theme_font_size_override("font_size", 54)

	banner.add_theme_color_override("font_color", GameUITheme.C_EMERALD)

	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)

	banner.position = Vector2(-220, 150)

	banner.custom_minimum_size = Vector2(440, 0)

	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(banner)

	var tween := create_tween()

	tween.tween_property(banner, "modulate:a", 0.0, 1.6).set_delay(0.5)

	tween.tween_callback(banner.queue_free)





## Give the in-game HUD the same four faces the menu uses, so the run and the

## menus are one design: Creepster for the big call-outs, Rubik Burned for

## headers and weapon names, Jersey 25 for every number you read at speed, and

## Oswald for the small print.

func _style_hud_labels() -> void:

	# Numbers: HP, XP and the grave counter are read mid-fight.

	health_label.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)

	health_label.add_theme_font_size_override("font_size", 22)

	health_label.add_theme_color_override("font_color", GameUITheme.C_TEXT)



	xp_label.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)

	xp_label.add_theme_font_size_override("font_size", 18)

	xp_label.add_theme_color_override("font_color", GameUITheme.C_EMERALD)



	graves_label.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)

	graves_label.add_theme_font_size_override("font_size", 18)

	graves_label.add_theme_color_override("font_color", GameUITheme.C_TEXT_DIM)



	# The gun in your hand is a header, not a number.

	weapon_label.add_theme_font_override("font", GameUITheme.FONT_HEAD)

	weapon_label.add_theme_font_size_override("font_size", 17)

	weapon_label.add_theme_color_override("font_color", GameUITheme.C_GOLD)

	# Rounds in the magazine, directly under the gun's name.
	ammo_label = Label.new()
	ammo_label.add_theme_font_override("font", GameUITheme.FONT_HEAD)
	ammo_label.add_theme_font_size_override("font_size", 15)
	ammo_label.add_theme_color_override("font_color", GameUITheme.C_GOLD.darkened(0.25))
	var weapon_row: Node = weapon_label.get_parent()
	weapon_row.add_child(ammo_label)
	weapon_row.move_child(ammo_label, weapon_label.get_index() + 1)



	# The end of the run gets the display face: it should stop you dead.

	game_over_label.add_theme_font_override("font", GameUITheme.FONT_DISPLAY)

	game_over_label.add_theme_font_size_override("font_size", 44)

	game_over_label.add_theme_color_override("font_color", GameUITheme.C_DANGER)



	# Objective header, rows and the level banner.

	if _obj_header != null:

		_obj_header.add_theme_font_override("font", GameUITheme.FONT_HEAD)

		_obj_header.add_theme_font_size_override("font_size", 17)

		_obj_header.add_theme_color_override("font_color", GameUITheme.C_EMERALD)

	for key in _obj_rows:

		var row: Node = _obj_rows[key]

		if not is_instance_valid(row):

			continue

		var title: Label = row.get_node_or_null("Title")

		var detail: Label = row.get_node_or_null("Detail")

		if title != null:

			title.add_theme_font_override("font", GameUITheme.FONT_HEAD)

			title.add_theme_font_size_override("font_size", 15)

			title.add_theme_color_override("font_color", GameUITheme.C_TEXT)

		if detail != null:

			detail.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)

			detail.add_theme_font_size_override("font_size", 15)

			detail.add_theme_color_override("font_color", GameUITheme.C_TEXT_DIM)



	# Between-levels card.

	if _between_title != null:

		_between_title.add_theme_font_override("font", GameUITheme.FONT_DISPLAY)

		_between_title.add_theme_color_override("font_color", GameUITheme.C_GOLD)

	if _between_detail != null:

		_between_detail.add_theme_font_override("font", GameUITheme.FONT_HEAD)

		_between_detail.add_theme_color_override("font_color", GameUITheme.C_TEXT)

	if _between_prompt != null:

		_between_prompt.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)

		_between_prompt.add_theme_color_override("font_color", GameUITheme.C_EMERALD)





func _bind_levels() -> void:

	var levels := get_tree().get_first_node_in_group("level_manager")

	if levels == null:

		return

	levels.level_started.connect(_on_level_started)

	levels.level_completed.connect(_on_level_completed)

	levels.run_completed.connect(_on_run_completed)





func _on_level_started(level_number: int, config: Dictionary) -> void:

	level_banner("LEVEL %d\n%s" % [level_number, String(config.get("name", ""))])

	# Fade in from black so each level opens rather than snapping on.

	if _fade.color.a < 0.99:

		_fade.color.a = 1.0

	fade_in(1.0)





func _bind_mission_timer() -> void:

	var timer := get_tree().get_first_node_in_group("mission_timer")

	if timer == null:

		return

	timer.time_updated.connect(_on_time_updated)

	timer.mission_completed.connect(_on_mission_completed)





func _on_time_updated(elapsed_seconds: float, spawners_remaining: int) -> void:

	timer_label.set_time_text(LeaderboardManager.format_time(elapsed_seconds))

	graves_label.text = "GRAVES  %d" % spawners_remaining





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

		_player_stats.stats_changed.connect(_refresh_stats_label)

		_refresh_stats_label()



	if _player.has_node("PlayerWeapon"):

		var weapon: Node = _player.get_node("PlayerWeapon")

		weapon.weapon_changed.connect(_on_weapon_changed)

		_on_weapon_changed(weapon.get_weapon_name())





func _on_health_changed(current: int, maximum: int) -> void:

	health_label.text = "HP %d / %d" % [current, maximum]





## One line of everything the player has stacked, so upgrades are visible.

func _stats_summary() -> String:

	if _player_stats == null:

		return ""

	var parts: Array[String] = []

	if _player_stats.damage_mult > 1.0:

		parts.append("DMG +%d%%" % int(round((_player_stats.damage_mult - 1.0) * 100.0)))

	if _player_stats.fire_rate_mult > 1.0:

		parts.append("RATE +%d%%" % int(round((_player_stats.fire_rate_mult - 1.0) * 100.0)))

	if _player_stats.move_speed_mult > 1.0:

		parts.append("SPD +%d%%" % int(round((_player_stats.move_speed_mult - 1.0) * 100.0)))

	var gun: int = _current_weapon_type()

	if gun >= 0:

		var shots: int = _player_stats.get_multishot(gun)

		var pierce: int = _player_stats.get_pierce(gun)

		var ls: int = _player_stats.get_lifesteal(gun)

		if shots > 0:

			parts.append("+%d SHOT" % shots)

		if pierce > 0:

			parts.append("PIERCE %d" % pierce)

		if ls > 0:

			parts.append("LS %d" % ls)

	return "  ".join(parts)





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

	# Cards belong to the gun in hand: ask the weapon what it is, so the panel

	# only offers things that make sense for it.

	level_up_panel.show_choices(level, _player_stats.roll_upgrade_choices(3, _current_weapon_type()))





## Which gun the player is holding, as player_weapon.gd's Type (-1 if unknown).

func _current_weapon_type() -> int:

	if _player == null:

		return -1

	var weapon := _player.get_node_or_null("PlayerWeapon")

	if weapon == null or not "current_type" in weapon:

		return -1

	return int(weapon.current_type)





func _on_upgrade_chosen(upgrade_id: String) -> void:

	if _player_stats != null and _player_health != null:

		# The card belongs to the gun that was in hand when it was picked.

		_player_stats.apply_upgrade(upgrade_id, _player_health, _current_weapon_type())

	# Say what the card just did, on screen, in numbers. Silent upgrades are the

	# reason a working card gets reported as broken.

	if _player != null and _player.has_node("PlayerWeapon"):

		var weapon: Node = _player.get_node("PlayerWeapon")

		if weapon.has_method("announce_upgrade"):

			weapon.announce_upgrade(upgrade_id)

	_pending_level_ups = maxi(_pending_level_ups - 1, 0)

	if _pending_level_ups > 0 and _player_xp != null:

		_open_level_up_panel(_player_xp.level)

	else:

		get_tree().paused = false





func _on_weapon_changed(weapon_name: String) -> void:

	weapon_label.text = "Weapon: %s" % weapon_name


## The magazine, under the weapon name. Blank for the flamethrower, which has
## fuel rather than rounds.
func _refresh_ammo_label() -> void:
	if _player == null or ammo_label == null:
		return
	var weapon: Node = _player.get_node_or_null("PlayerWeapon")
	if weapon == null:
		return
	var text: String = ""
	if weapon.has_method("ammo_text"):
		text = String(weapon.ammo_text())
	ammo_label.text = text





func _refresh_stats_label() -> void:

	var summary := _stats_summary()

	weapon_label.text = "Weapon: %s%s" % [

		_player.get_node("PlayerWeapon").get_weapon_name() if _player != null and _player.has_node("PlayerWeapon") else "",

		("\n" + summary) if summary != "" else ""

	]





func flash_damage() -> void:

	if damage_vignette.has_method("flash"):

		damage_vignette.flash()





func _on_player_died() -> void:

	# A campaign run banks its XP too: dying on level 8 still bought something,
	# which is the whole point of the Supply Cache.
	var reached := 1
	var levels := get_node_or_null("../LevelManager")
	if levels != null and "current_level" in levels:
		reached = int(levels.current_level)
	var banked := _bank_run(reached)

	_show_end_screen("GAME OVER\nLevel %d\n\n+%d XP banked in the Supply Cache" % [reached, banked])





func _on_mission_completed() -> void:

	# The between-levels screen handles this now.

	pass





## Mission list in the top-right: what you're here to do, and how far along.

func _build_objective_panel() -> void:

	_obj_panel = PanelContainer.new()

	_obj_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)

	_obj_panel.offset_left = -340.0

	_obj_panel.offset_right = -18.0

	_obj_panel.offset_top = 18.0

	_obj_panel.custom_minimum_size = Vector2(322, 0)

	_obj_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN

	_obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE



	var style := StyleBoxFlat.new()

	style.bg_color = Color(0.04, 0.06, 0.04, 0.82)

	style.border_color = Color(0.42, 0.50, 0.32, 0.85)

	style.set_border_width_all(2)

	style.set_corner_radius_all(6)

	style.set_content_margin_all(12.0)

	_obj_panel.add_theme_stylebox_override("panel", style)



	var vbox := VBoxContainer.new()

	vbox.add_theme_constant_override("separation", 6)

	_obj_panel.add_child(vbox)



	var header := Label.new()

	header.text = "OBJECTIVES"

	header.add_theme_font_override("font", GameUITheme.FONT_HEAD)

	header.add_theme_font_size_override("font_size", 17)

	header.add_theme_color_override("font_color", GameUITheme.C_EMERALD)

	header.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

	header.add_theme_constant_override("outline_size", 4)

	vbox.add_child(header)

	_obj_header = header



	_obj_list = VBoxContainer.new()

	_obj_list.add_theme_constant_override("separation", 6)

	vbox.add_child(_obj_list)



	add_child(_obj_panel)





func _bind_objectives() -> void:

	var objectives := get_tree().get_first_node_in_group("objectives")

	if objectives == null:

		return

	objectives.objective_added.connect(_on_objective_added)

	objectives.objective_progress.connect(_on_objective_progress)

	objectives.objective_completed.connect(_on_objective_completed)





func _clear_objective_rows() -> void:

	for row in _obj_rows.values():

		if is_instance_valid(row):

			row.queue_free()

	_obj_rows.clear()





func _on_objective_added(objective: Dictionary) -> void:

	_clear_objective_rows()



	var row := VBoxContainer.new()

	row.add_theme_constant_override("separation", 0)

	_obj_list.add_child(row)



	var title := Label.new()

	title.name = "Title"

	title.add_theme_font_override("font", GameUITheme.FONT_HEAD)

	title.add_theme_font_size_override("font_size", 15)

	title.add_theme_color_override("font_color", Color(0.94, 0.92, 0.80))

	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

	title.add_theme_constant_override("outline_size", 3)

	row.add_child(title)



	var detail := Label.new()

	detail.name = "Detail"

	detail.add_theme_font_override("font", GameUITheme.FONT_NUMBERS)

	detail.add_theme_font_size_override("font_size", 15)

	detail.add_theme_color_override("font_color", Color(0.66, 0.72, 0.60))

	detail.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

	detail.add_theme_constant_override("outline_size", 3)

	row.add_child(detail)



	_obj_rows[objective["title"]] = row

	_refresh_objective_row(objective)





func _refresh_objective_row(objective: Dictionary) -> void:

	var row: Node = _obj_rows.get(objective["title"])

	if row == null or not is_instance_valid(row):

		return

	var title: Label = row.get_node("Title")

	var detail: Label = row.get_node("Detail")



	var target := float(objective["target"])

	var progress := float(objective["progress"])

	var is_timed: bool = String(objective["kind"]) == "survive"



	if objective["done"]:

		title.text = "✓  " + String(objective["title"])

		title.add_theme_color_override("font_color", Color(0.55, 0.85, 0.50))

		detail.text = String(objective["detail"])

	else:

		title.text = String(objective["title"])

		if is_timed:

			detail.text = "%s  —  %s left" % [

				objective["detail"],

				_fmt_time(maxf(target - progress, 0.0)),

			]

		else:

			detail.text = "%s  (%d/%d)" % [

				objective["detail"],

				int(progress),

				int(target),

			]





func _fmt_time(seconds: float) -> String:

	var total := int(ceil(seconds))

	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]





func _on_objective_progress(objective: Dictionary) -> void:

	_refresh_objective_row(objective)





func _on_objective_completed(objective: Dictionary) -> void:

	_refresh_objective_row(objective)

	FXManager.play_stinger(&"xp_pickup", -10.0)





## Full-screen black layer used to fade between levels and back to the menu.

func _build_fade_layer() -> void:

	_fade = ColorRect.new()

	_fade.color = Color(0, 0, 0, 0)

	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)

	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(_fade)





## Fade to black. Returns when the screen is fully dark.

func fade_out(duration: float = 0.9) -> void:

	var tween := create_tween()

	tween.tween_property(_fade, "color:a", 1.0, duration)

	await tween.finished





## Fade back in from black.

func fade_in(duration: float = 0.9) -> void:

	var tween := create_tween()

	tween.tween_property(_fade, "color:a", 0.0, duration)

	await tween.finished





## Build the "level cleared / next level" card shown between levels.

func _build_between_panel() -> void:

	_between_levels = PanelContainer.new()

	_between_levels.set_anchors_preset(Control.PRESET_CENTER)

	_between_levels.custom_minimum_size = Vector2(560, 0)

	_between_levels.offset_left = -280.0

	_between_levels.offset_right = 280.0

	_between_levels.offset_top = -150.0

	_between_levels.offset_bottom = 150.0



	var style := StyleBoxFlat.new()

	style.bg_color = Color(0.05, 0.07, 0.05, 0.96)

	style.border_color = Color(0.55, 0.62, 0.38, 0.95)

	style.set_border_width_all(3)

	style.set_corner_radius_all(10)

	style.set_content_margin_all(28.0)

	_between_levels.add_theme_stylebox_override("panel", style)



	var vbox := VBoxContainer.new()

	vbox.add_theme_constant_override("separation", 14)

	_between_levels.add_child(vbox)



	_between_title = Label.new()

	_between_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_between_title.add_theme_font_size_override("font_size", 38)

	_between_title.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))

	_between_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

	_between_title.add_theme_constant_override("outline_size", 7)

	vbox.add_child(_between_title)



	_between_detail = Label.new()

	_between_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_between_detail.add_theme_font_size_override("font_size", 18)

	_between_detail.add_theme_color_override("font_color", Color(0.82, 0.86, 0.76))

	vbox.add_child(_between_detail)



	_between_prompt = Label.new()

	_between_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_between_prompt.add_theme_font_size_override("font_size", 20)

	_between_prompt.add_theme_color_override("font_color", Color(0.6, 0.85, 0.6))

	vbox.add_child(_between_prompt)



	add_child(_between_levels)

	_between_levels.visible = false





func _on_level_completed(cleared_level: int, next_config: Dictionary) -> void:

	var timer := get_tree().get_first_node_in_group("mission_timer")

	var elapsed: float = timer.get_elapsed_time() if timer != null and timer.has_method("get_elapsed_time") else 0.0



	FXManager.play_stinger(&"level_cleared", -6.0)



	# Let the last kill land, then sink into black for the interlude.

	await get_tree().create_timer(0.8, true, false, true).timeout

	await fade_out(1.1)



	_between_title.text = "LEVEL %d CLEARED" % cleared_level

	_between_detail.text = "Time: %s\n\nNEXT: LEVEL %d — %s\n%d graveyards  ·  %.0f%% tougher" % [

		LeaderboardManager.format_time(elapsed),

		cleared_level + 1,

		String(next_config.get("name", "")),

		int(next_config.get("spawners_per_type", 0)) * 4,

		(float(next_config.get("hp_mult", 1.0)) - 1.0) * 100.0,

	]

	_between_prompt.text = "Press ENTER or A to continue"

	_between_levels.visible = true

	get_tree().paused = true

	# The card comes up out of the dark, then we wait for the player.

	await fade_in(1.0)





func _input(event: InputEvent) -> void:

	# Survival never builds the between-levels card.
	if _between_levels == null or not _between_levels.visible:
		return

	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_ENTER):

		_between_prompt.text = ""

		# Handled before the level change, not after: _begin_next_level waits
		# on a fade and then rebuilds the board, so the viewport this call needs
		# can already be gone by the time it returns.
		_mark_input_handled()

		_begin_next_level()





## Fade to black, rebuild the board, then rise into the new level.

func _begin_next_level() -> void:

	await fade_out(0.8)

	_between_levels.visible = false

	var levels := get_tree().get_first_node_in_group("level_manager")

	if levels != null and levels.has_method("continue_to_next_level"):

		levels.continue_to_next_level()

	FXManager.play_stinger(&"level_start", -8.0)

	get_tree().paused = false

	await get_tree().create_timer(0.35, true, false, true).timeout

	await fade_in(1.2)





func _on_run_completed(final_level: int) -> void:

	var timer := get_tree().get_first_node_in_group("mission_timer")

	var elapsed: float = timer.get_elapsed_time() if timer != null and timer.has_method("get_elapsed_time") else 0.0

	LeaderboardManager.submit_run("Samuel", elapsed, true)

	# The run is over: bank its XP as currency and level the survivor up. This
	# happens win or lose, which is what makes every run worth playing.
	var banked := _bank_run(final_level)

	var time_text := LeaderboardManager.format_time(elapsed)

	_show_end_screen("All %d Levels Cleared!\nTime: %s\n\n+%d XP banked in the Supply Cache\n\nPress A or Enter to return to the menu" % [final_level, time_text, banked])





## Bank a finished run and return the XP it paid out.
func _bank_run(level_reached: int) -> int:
	var cache := get_node_or_null("/root/SupplyCache")
	if cache == null:
		return 0
	var kills := 0
	var survival: Node = get_tree().get_first_node_in_group("survival_mode")
	if survival != null and survival.has_method("kill_count"):
		kills = survival.kill_count()
	elif has_method("_kill_count"):
		kills = int(get("_kill_count"))
	var before := int(cache.scrap)
	cache.bank_run(level_reached, kills, 0)
	return int(cache.scrap) - before


## Big centred message for level transitions.

func level_banner(text: String) -> void:

	var banner := Label.new()

	banner.text = text

	banner.set_anchors_preset(Control.PRESET_CENTER)

	banner.offset_left = -300.0

	banner.offset_right = 300.0

	banner.offset_top = -60.0

	banner.offset_bottom = 20.0

	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	banner.add_theme_font_size_override("font_size", 40)

	banner.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))

	banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))

	banner.add_theme_constant_override("outline_size", 8)

	add_child(banner)



	var tween := create_tween()

	tween.tween_interval(1.4)

	tween.tween_property(banner, "modulate:a", 0.0, 0.5)

	tween.tween_callback(banner.queue_free)





func _show_end_screen(message: String) -> void:

	if _game_ended:

		return

	_game_ended = true

	# Never leave the between-levels card up behind the end screen.

	_between_levels.visible = false

	FXManager.play_stinger(&"run_over", -5.0)

	game_over_label.text = message

	game_over_detail.text = _death_detail()

	game_over_panel.visible = true

	get_tree().paused = true

	# Focus the resume button so a controller or keyboard lands on it straight
	# away instead of having to hunt for it.
	game_over_resume.grab_focus()


## One line under the title saying where the player is going back to.
func _death_detail() -> String:

	if _survival:

		return "The horde got you. There is no checkpoint in an endless run."

	var levels := get_tree().get_first_node_in_group("level_manager")

	var where := 1

	if levels != null:

		where = int(levels.current_level)

	return "You died on level %d.\nResume starts that level again from the top." % where


## Style the end screen with the game's own look, so it matches every other
## panel instead of sitting there as an unstyled box.
func _style_end_screen() -> void:

	game_over_panel.add_theme_stylebox_override(
		"panel",
		GameUITheme.make_panel_style(GameUITheme.C_BG_DEEP, 12, GameUITheme.C_DANGER, 3)
	)

	game_over_label.add_theme_font_override("font", GameUITheme.FONT_DISPLAY)

	game_over_label.add_theme_font_size_override("font_size", 52)

	game_over_label.add_theme_color_override("font_color", GameUITheme.C_DANGER)

	game_over_detail.add_theme_font_override("font", GameUITheme.UI_FONT)

	game_over_detail.add_theme_font_size_override("font_size", 18)

	game_over_detail.add_theme_color_override("font_color", GameUITheme.C_TEXT_DIM)

	for button in [game_over_resume, game_over_quit]:

		button.add_theme_font_override("font", GameUITheme.FONT_HEAD)

		button.add_theme_font_size_override("font_size", 22)

		button.add_theme_stylebox_override(
			"normal",
			GameUITheme.make_button_style(GameUITheme.C_BUTTON, 8, GameUITheme.C_BORDER, 2)
		)

		button.add_theme_stylebox_override(
			"hover",
			GameUITheme.make_button_style(GameUITheme.C_BUTTON_HOT, 8, GameUITheme.C_BORDER_HOT, 2)
		)

		button.add_theme_stylebox_override(
			"focus",
			GameUITheme.make_button_style(GameUITheme.C_BUTTON_HOT, 8, GameUITheme.C_BORDER_HOT, 3)
		)

		button.add_theme_color_override("font_color", GameUITheme.C_TEXT)

		button.add_theme_color_override("font_hover_color", GameUITheme.C_EMERALD)

	game_over_resume.pressed.connect(_resume_from_checkpoint)

	game_over_quit.pressed.connect(_back_to_menu)


## Restart at the checkpointed level. The scene is rebuilt, so the checkpoint
## is banked in the autoload before the reload, and the level manager reads it
## on the first frame of the new run.
func _resume_from_checkpoint() -> void:

	get_tree().paused = false

	Engine.time_scale = 1.0

	RunCheckpoint.arm_resume()

	get_tree().change_scene_to_file("res://scenes/main.tscn")





## Leave the run and go back to the title screen.

func _back_to_menu() -> void:

	get_tree().paused = false

	Engine.time_scale = 1.0

	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")





func _process(_delta: float) -> void:

	_refresh_ammo_label()

	if _survival:

		_tick_survival_clock()

		_tick_boss_bar()

	# The between-levels screen takes the input instead of the weapon wheel.
	# Survival never builds that card, so it cannot be read there.
	if _between_levels != null and _between_levels.visible:
		return

	if _game_ended:

		return

	var wheel := get_tree().get_first_node_in_group("weapon_wheel")

	if wheel == null:

		return

	if Input.is_action_just_pressed("weapon_swap") and not wheel.visible:

		wheel.open_wheel()

		# The wheel owns the button once it is open: the release that closes it
		# must not also land on anything behind it.
		_mark_input_handled()

		return





## Mark the input handled, safely. Anything that changes the scene frees this
## HUD, so once an awaited or scene-changing call returns there may be no
## viewport left to mark. Called BEFORE such a call, and guarded either way.
func _mark_input_handled() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:

	# Esc / joypad 6. toggle_pause() itself refuses to open during the

	# level-up draft or the between-levels card, so this is safe up here.

	if event.is_action_pressed("pause_game"):

		toggle_pause()

		_mark_input_handled()

		return



	if level_up_panel.visible:

		if level_up_panel.handle_ui_input(event):

			return

		return



	if not game_over_panel.visible:

		return



	# The two buttons are the only way out of the end screen, so a stray Enter
	# cannot quit the run. Escape and R still mean quit.
	if event is InputEventKey and event.pressed and (event.keycode == KEY_R or event.keycode == KEY_ESCAPE):

		# Handled before the scene change, not after: _back_to_menu frees this
		# HUD with the rest of the scene, so the viewport is gone by the next
		# line.
		_mark_input_handled()

		_back_to_menu()





# ------------------------------------------------------------------ pause

## Full-screen pause overlay: Resume / Settings / Exit.

func _build_pause_panel() -> void:

	var root := Control.new()

	root.name = "PauseScreen"

	root.set_anchors_preset(Control.PRESET_FULL_RECT)

	root.mouse_filter = Control.MOUSE_FILTER_STOP

	root.process_mode = Node.PROCESS_MODE_ALWAYS

	root.visible = false

	add_child(root)

	_pause_panel = root



	var dim := ColorRect.new()

	dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	dim.color = Color(0.02, 0.03, 0.02, 0.78)

	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE

	root.add_child(dim)



	var panel := PanelContainer.new()

	panel.set_anchors_preset(Control.PRESET_CENTER)

	panel.custom_minimum_size = Vector2(420, 0)

	panel.offset_left = -210.0

	panel.offset_right = 210.0

	panel.offset_top = -170.0

	panel.offset_bottom = 170.0

	panel.add_theme_stylebox_override("panel", GameUITheme.make_panel_style())

	root.add_child(panel)



	var vbox := VBoxContainer.new()

	vbox.add_theme_constant_override("separation", 16)

	panel.add_child(vbox)



	var title := GameUITheme.display_label("PAUSED", 48, GameUITheme.C_GOLD)

	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	vbox.add_child(title)



	var spacer := Control.new()

	spacer.custom_minimum_size = Vector2(0, 10)

	vbox.add_child(spacer)



	for entry in [

		["Resume", _on_pause_resume],

		["Settings", _on_pause_settings],

		["Exit", _on_pause_exit],

	]:

		var button := Button.new()

		button.text = entry[0]

		button.custom_minimum_size = Vector2(0, 52)

		button.add_theme_font_size_override("font_size", 22)

		button.pressed.connect(entry[1])

		vbox.add_child(button)

		_pause_buttons.append(button)



	_build_pause_settings(root)





## The same settings list the main menu shows, reachable without leaving the

## run. Both read and write the one saved file, so they can never disagree.

func _build_pause_settings(parent: Control) -> void:

	var panel := PanelContainer.new()

	panel.set_anchors_preset(Control.PRESET_CENTER)

	panel.custom_minimum_size = Vector2(640, 0)

	panel.offset_left = -320.0

	panel.offset_right = 320.0

	panel.offset_top = -330.0

	panel.offset_bottom = 330.0

	panel.add_theme_stylebox_override("panel", GameUITheme.make_panel_style())

	panel.visible = false

	parent.add_child(panel)

	_pause_settings_panel = panel



	var vbox := VBoxContainer.new()

	vbox.add_theme_constant_override("separation", 12)

	panel.add_child(vbox)



	var title := GameUITheme.display_label("SETTINGS", 40, GameUITheme.C_GOLD)

	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	vbox.add_child(title)



	var scroll := ScrollContainer.new()

	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL

	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	vbox.add_child(scroll)



	var list := VBoxContainer.new()

	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	list.set_script(load("res://scripts/settings_panel.gd"))

	scroll.add_child(list)

	list.closed.connect(_on_pause_settings_back)

	_pause_settings_list = list





func toggle_pause() -> void:

	if _paused:

		_on_pause_resume()

	else:

		_open_pause()





func _open_pause() -> void:

	# Don't fight the level-up draft or the between-levels card.

	if level_up_panel.visible or (_between_levels != null and _between_levels.visible):

		return

	if _game_ended:

		return

	_paused = true

	_pause_settings_panel.visible = false

	_pause_panel.visible = true

	get_tree().paused = true

	if not _pause_buttons.is_empty():

		_pause_buttons[0].grab_focus()





func _on_pause_resume() -> void:

	_paused = false

	_pause_panel.visible = false

	_pause_settings_panel.visible = false

	get_tree().paused = false





func _on_pause_settings() -> void:

	# Rebuild so the sliders show what the main menu last saved.

	if is_instance_valid(_pause_settings_list):

		_pause_settings_list.build()

		_pause_settings_list.focus_first()

	_pause_settings_panel.visible = true





func _on_pause_settings_back() -> void:

	_pause_settings_panel.visible = false





func _on_pause_exit() -> void:

	_back_to_menu()
