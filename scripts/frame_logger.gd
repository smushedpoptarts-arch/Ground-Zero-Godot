extends Node

## Frame-time logger. Watches every frame while the game runs and keeps the
## worst ones, each stamped with what the game was doing at that moment, so a
## stutter can be traced to a cause instead of guessed at.
##
## It costs one dictionary write per frame and nothing else. Turn it off with
## `enabled = false` in the inspector, or by deleting this node from main.tscn.
##
## The log is written to user://frame_log.txt when the game quits, and can be
## flushed at any time with `dump()`.

@export var enabled: bool = true

## Frames slower than this are recorded, in milliseconds.
@export var slow_frame_ms: float = 12.0

## How many of the worst frames to keep in memory.
@export var keep_worst: int = 20

const LOG_PATH := "user://frame_log.txt"

## A rolling window of recent frame times, so a spike can show how sudden it is.
const WINDOW := 60

var _worst: Array = []
var _recent: Array = []
var _frames: int = 0
var _total_ms: float = 0.0
var _worst_seen: float = 0.0
var _last_dump_frame: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("[FrameLogger] watching for frames slower than ", slow_frame_ms, " ms")


func _process(_delta: float) -> void:
	if not enabled:
		return

	var ms: float = 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)
	# get_frames_per_second() is smoothed; measure the real gap instead.
	ms = _real_frame_ms()

	_frames += 1
	_total_ms += ms
	_recent.append(ms)
	if _recent.size() > WINDOW:
		_recent.pop_front()

	if ms > _worst_seen:
		_worst_seen = ms

	if ms >= slow_frame_ms:
		_worst.append(_snapshot(ms))
		if _worst.size() > keep_worst:
			# Drop the fastest of the kept frames, keeping the truly worst.
			var slowest_index := 0
			for i in range(1, _worst.size()):
				if float(_worst[i]["ms"]) < float(_worst[slowest_index]["ms"]):
					slowest_index = i
			_worst.remove_at(slowest_index)


var _last_ticks: int = 0


## The real time since the previous frame, in milliseconds.
func _real_frame_ms() -> float:
	var now := Time.get_ticks_usec()
	if _last_ticks == 0:
		_last_ticks = now
		return 0.0
	var ms := float(now - _last_ticks) / 1000.0
	_last_ticks = now
	return ms


## Everything that might explain a slow frame, gathered at that instant.
func _snapshot(ms: float) -> Dictionary:
	var scene := get_tree().current_scene
	var enemies := 0
	var pickups := 0
	var fx := 0
	var bullets := 0
	if scene != null:
		var e := scene.get_node_or_null("Enemies")
		if e != null:
			enemies = e.get_child_count()
		var p := scene.get_node_or_null("Pickups")
		if p != null:
			pickups = p.get_child_count()
		var f := scene.get_node_or_null("FX")
		if f != null:
			fx = f.get_child_count()
		var b := scene.get_node_or_null("Bullets")
		if b != null:
			bullets = b.get_child_count()

	var recent_avg := 0.0
	if _recent.size() > 0:
		for v in _recent:
			recent_avg += float(v)
		recent_avg /= float(_recent.size())

	return {
		"ms": snappedf(ms, 0.01),
		"frame": _frames,
		"time": Time.get_time_string_from_system(),
		"recent_avg_ms": snappedf(recent_avg, 0.01),
		"nodes": get_tree().get_node_count(),
		"enemies": enemies,
		"pickups": pickups,
		"fx": fx,
		"bullets": bullets,
		"time_scale": Engine.time_scale,
	}


## Write what has been gathered so far to the log file.
func dump() -> void:
	var f := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("[FrameLogger] could not open ", LOG_PATH)
		return

	var avg := _total_ms / float(maxi(_frames, 1))
	f.store_line("EMERALD DECAY GROUND ZERO - FRAME LOG")
	f.store_line("frames: %d   average: %.2f ms   worst: %.2f ms" % [_frames, avg, _worst_seen])
	f.store_line("slow threshold: %.1f ms   kept: %d" % [slow_frame_ms, _worst.size()])
	f.store_line("")
	f.store_line("WORST FRAMES (slowest first)")

	var sorted := _worst.duplicate()
	sorted.sort_custom(func(a, b): return float(a["ms"]) > float(b["ms"]))

	for s in sorted:
		f.store_line("  %7.2f ms   frame %-7d  %s" % [s["ms"], s["frame"], s["time"]])
		f.store_line("            recent avg %.2f ms | nodes %d | enemies %d | bullets %d | fx %d | pickups %d | time_scale %.2f" % [
			s["recent_avg_ms"], s["nodes"], s["enemies"], s["bullets"], s["fx"], s["pickups"], s["time_scale"]])

	f.store_line("")
	f.store_line("Log written to: " + ProjectSettings.globalize_path(LOG_PATH))
	f.close()
	print("[FrameLogger] wrote ", ProjectSettings.globalize_path(LOG_PATH))


func _exit_tree() -> void:
	if enabled and _worst.size() > 0:
		dump()
