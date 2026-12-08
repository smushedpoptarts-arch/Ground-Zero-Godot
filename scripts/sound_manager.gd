extends Node

## The game's sound. Real recorded effects from the Sound FX Starter Pack,
## loaded once and played on a pool of players so overlapping gunfire never
## cuts itself off.
##
## Gun, hit and death sounds play on the SFX bus (the SFX slider), UI sounds
## too. Music is MusicManager's job and lives on the Music bus.

## name -> file. One line per sound, so swapping a file is a one-word change.
const FILES := {
	# guns
	"gun_pistol": "res://audio/sfx/gun_pistol.wav",
	"gun_rifle": "res://audio/sfx/gun_rifle.wav",
	"gun_shotgun": "res://audio/sfx/gun_shotgun.wav",
	"gun_rocket": "res://audio/sfx/gun_rocket.wav",
	"gun_flame": "res://audio/sfx/gun_flame.wav",
	# impacts
	"hit_flesh": "res://audio/sfx/hit_flesh.wav",
	"hit_metal": "res://audio/sfx/hit_metal.wav",
	"hit_wood": "res://audio/sfx/hit_wood.wav",
	"explosion": "res://audio/sfx/explosion.wav",
	"enemy_death": "res://audio/sfx/enemy_death.wav",
	# player
	"heal": "res://audio/sfx/heal.wav",
	"health_low": "res://audio/sfx/health_low.wav",
	"dash": "res://audio/sfx/dash.wav",
	"weapon_pickup": "res://audio/sfx/weapon_pickup.wav",
	"upgrade_pick": "res://audio/sfx/upgrade_pick.wav",
	# stingers
	"level_up": "res://audio/sfx/level_up.wav",
	"level_cleared": "res://audio/sfx/level_cleared.wav",
	"level_start": "res://audio/sfx/level_start.wav",
	"run_over": "res://audio/sfx/run_over.wav",
	"menu_open": "res://audio/sfx/menu_open.wav",
	# ui
	"ui_hover": "res://audio/sfx/ui_hover.wav",
	"ui_click": "res://audio/sfx/ui_click.wav",
	"ui_error": "res://audio/sfx/ui_error.wav",
}

## How many sounds can overlap before the oldest is stolen.
const VOICE_COUNT := 16

var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in FILES.keys():
		var stream: AudioStream = load(FILES[key])
		if stream != null:
			_sounds[key] = stream
	for i in VOICE_COUNT:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)


## Play a sound by name. Unknown names are ignored, never an error, so a
## missing file can never stop the game.
func play(sound_name: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var key := String(sound_name)
	if not _sounds.has(key):
		return
	var player := _pick_player()
	player.stream = _sounds[key]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## A stinger on its own player so a big moment is never cut off by gunfire.
func play_stinger(sound_name: StringName, volume_db: float = 0.0) -> void:
	var key := String(sound_name)
	if not _sounds.has(key):
		return
	var player := AudioStreamPlayer.new()
	player.bus = &"SFX"
	player.stream = _sounds[key]
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## A free voice, or the next one in line if they are all busy.
func _pick_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	_next = (_next + 1) % _players.size()
	return _players[_next]
