extends Node

var player_name: String = ""
var entries: Array = []

func _get_save_path() -> String:
	return "user://leaderboard.json"

func _ready():
	load_data()

func save_data() -> void:
	var data: Dictionary = {"player_name": player_name, "entries": entries}
	var file := FileAccess.open(_get_save_path(), FileAccess.WRITE)
	if file:
		var json_text: String = JSON.stringify(data, "\t")
		file.store_string(json_text)

func load_data() -> void:
	if not FileAccess.file_exists(_get_save_path()): return
	var text := FileAccess.get_file_as_string(_get_save_path())
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		player_name = parsed.get("player_name", "")
		entries = parsed.get("entries", [])
	
func set_player_name(new_name: String) -> void:
	new_name = new_name.strip_edges()
	if new_name == "": return
	player_name = new_name
	save_data()

func record_run(wave_reached: int) -> void:
	var run_name: String = player_name if player_name != "" else "Monke"
	entries.append({"name": run_name, "wave": wave_reached})
	entries.sort_custom(func(a,b): return a["wave"] > b["wave"])
	if entries.size() > 10: entries.resize(10)
	save_data()

func has_player_name() -> bool: 
	return player_name != ""
