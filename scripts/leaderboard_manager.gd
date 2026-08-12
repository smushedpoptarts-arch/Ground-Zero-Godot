extends Node

const SAVE_PATH := "user://leaderboards.json"
const MAX_ENTRIES := 10

var entries: Array[Dictionary] = []


func _ready() -> void:
	load_entries()


func load_entries() -> void:
	entries.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return

	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		for item in parsed:
			if item is Dictionary and item.has("elapsed"):
				entries.append(item)
	_sort_entries()


func save_entries() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(entries))


func submit_run(player_name: String, elapsed_seconds: float, won: bool) -> void:
	if not won:
		return

	var display_name := player_name.strip_edges()
	if display_name.is_empty():
		display_name = "Hunter"

	entries.append({
		"name": display_name,
		"elapsed": elapsed_seconds,
	})
	_sort_entries()
	while entries.size() > MAX_ENTRIES:
		entries.pop_back()
	save_entries()


func get_display_lines() -> PackedStringArray:
	if entries.is_empty():
		return PackedStringArray(["No times yet.", "Clear all graves to set a record!"])

	var lines := PackedStringArray()
	for i in entries.size():
		var entry: Dictionary = entries[i]
		lines.append(
			"%d. %s  —  %s" % [
				i + 1,
				entry.get("name", "???"),
				format_time(float(entry.get("elapsed", 0.0))),
			]
		)
	return lines


func format_time(seconds: float) -> String:
	var total := int(seconds)
	var minutes := int(total / 60.0)
	var secs := total % 60
	return "%02d:%02d" % [minutes, secs]


func _sort_entries() -> void:
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("elapsed", INF)) < float(b.get("elapsed", INF))
	)
