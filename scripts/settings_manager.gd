extends Node

## Every setting the game has, in one place, saved to user://settings.cfg.
##
## Both the main menu and the pause menu read and write through this node, so
## a volume changed in one is the volume in the other the moment you go back.
## Autoloaded, so anything can read Settings.master_volume at any time.

signal changed(key: String, value: Variant)

const SAVE_PATH := "user://settings.cfg"
const SECTION := "settings"

## Set by Player.gd so mouse sensitivity can scale the player's look input.
## Kept here so the settings screen never has to reach into the scene tree.
var _mouse_aim_scale: float = 1.0

# --- audio -----------------------------------------------------------------
var master_volume: float = 0.8
var music_volume: float = 0.65
var sfx_volume: float = 0.85

# --- display ---------------------------------------------------------------
var fullscreen: bool = false
var show_fps: bool = false

# --- controls --------------------------------------------------------------
## Mouse sensitivity, 0.1x .. 3.0x. Aiming with the mouse is scaled by this.
var mouse_sensitivity: float = 1.0
## Gamepad aim stick sensitivity, 0.1x .. 3.0x.
var gamepad_sensitivity: float = 1.0
## Gamepad aim stick dead zone, 0.0 .. 0.9. Below this the stick is ignored.
var gamepad_deadzone: float = 0.2

# --- feel ------------------------------------------------------------------
var screen_shake: bool = true
var hit_stop: bool = true

## Every key we save, with its default. Used by load() to survive a missing
## key in an older settings file.
const DEFAULTS := {
	"master_volume": 0.8,
	"music_volume": 0.65,
	"sfx_volume": 0.85,
	"fullscreen": false,
	"show_fps": false,
	"mouse_sensitivity": 1.0,
	"gamepad_sensitivity": 1.0,
	"gamepad_deadzone": 0.2,
	"screen_shake": true,
	"hit_stop": true,
}


func _ready() -> void:
	load_settings()
	apply_all()


# ------------------------------------------------------------------ load/save

func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	for key in DEFAULTS.keys():
		var fallback = DEFAULTS[key]
		set(key, config.get_value(SECTION, key, fallback))


func save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	for key in DEFAULTS.keys():
		config.set_value(SECTION, key, get(key))
	config.save(SAVE_PATH)


## Set one setting by its key, clamp it, apply it, save it.
func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		return
	match key:
		"master_volume", "music_volume", "sfx_volume":
			value = clampf(float(value), 0.0, 1.0)
		"mouse_sensitivity", "gamepad_sensitivity":
			value = clampf(float(value), 0.1, 3.0)
		"gamepad_deadzone":
			value = clampf(float(value), 0.0, 0.9)
		_:
			value = bool(value)
	set(key, value)
	_apply_one(key)
	save_settings()
	changed.emit(key, value)


func get_value(key: String) -> Variant:
	return get(key) if DEFAULTS.has(key) else null


func reset_to_defaults() -> void:
	for key in DEFAULTS.keys():
		set(key, DEFAULTS[key])
	apply_all()
	save_settings()
	changed.emit("*", null)


# --------------------------------------------------------------------- apply

func apply_all() -> void:
	_apply_audio()
	_apply_display()
	_apply_feel()
	_apply_controls()


func _apply_one(key: String) -> void:
	match key:
		"master_volume", "music_volume", "sfx_volume":
			_apply_audio()
		"fullscreen":
			_apply_display()
		"show_fps":
			_apply_fps()
		"screen_shake", "hit_stop":
			_apply_feel()
		"mouse_sensitivity", "gamepad_sensitivity", "gamepad_deadzone":
			_apply_controls()


func _apply_audio() -> void:
	_set_bus_linear(&"Master", master_volume)
	_set_bus_linear(&"Music", music_volume)
	_set_bus_linear(&"SFX", sfx_volume)


func _set_bus_linear(bus_name: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(linear, 0.0001, 1.0)))


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	_apply_fps()


func _apply_fps() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if show_fps:
		Performance.add_custom_monitor("fps", _fps_monitor)
	else:
		if Performance.has_custom_monitor("fps"):
			Performance.remove_custom_monitor("fps")


func _fps_monitor() -> float:
	return Engine.get_frames_per_second()


func _apply_feel() -> void:
	# FXManager is autoloaded before this node in project.godot, but guard
	# anyway so a settings screen never crashes on a missing node.
	var fx := get_node_or_null("/root/FXManager")
	if fx == null:
		return
	if "hit_stop_enabled" in fx:
		fx.hit_stop_enabled = hit_stop
	if "shake_enabled" in fx:
		fx.shake_enabled = screen_shake


func _apply_controls() -> void:
	# Player.gd reads these live every frame, so nothing to push.
	_mouse_aim_scale = mouse_sensitivity
