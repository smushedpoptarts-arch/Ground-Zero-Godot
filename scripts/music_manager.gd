extends Node

## Music for the whole game, on its own audio bus so the Music slider can turn
## it down without touching a single gunshot.
##
## Two players crossfade into each other, so moving from the menu to a run
## fades rather than cuts. Everything here is safe to call from any scene.

const TRACKS := {
	"menu": preload("res://audio/music/menu_dreamscape.wav"),
	"game": preload("res://audio/music/game_nightmare.wav"),
}

## Seconds for a full crossfade from one track to the next.
@export var crossfade_time: float = 2.5
## Music sits under the effects on purpose.
@export var track_volume_db: float = -7.0

var current_key: String = ""
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = -80.0
		add_child(player)
		_players.append(player)


## Fade to a named track. Asking for the track already playing does nothing,
## so it is safe to call on every scene change.
func play(key: String, fade: float = -1.0) -> void:
	if not TRACKS.has(key) or key == current_key:
		return
	var fade_time: float = crossfade_time if fade < 0.0 else fade
	current_key = key

	var next := 1 - _active
	var incoming := _players[next]
	incoming.stream = TRACKS[key]
	incoming.volume_db = -80.0
	incoming.play()
	_active = next

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(incoming, "volume_db", track_volume_db, fade_time)
	for i in _players.size():
		if i == next:
			continue
		var outgoing := _players[i]
		if outgoing.playing:
			_tween.tween_property(outgoing, "volume_db", -80.0, fade_time)
			_tween.chain().tween_callback(outgoing.stop)


func stop(fade: float = 1.0) -> void:
	current_key = ""
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_parallel(true)
	for player in _players:
		if player.playing:
			_tween.tween_property(player, "volume_db", -80.0, fade)
	_tween.chain().tween_callback(_stop_all)


func _stop_all() -> void:
	for player in _players:
		player.stop()
