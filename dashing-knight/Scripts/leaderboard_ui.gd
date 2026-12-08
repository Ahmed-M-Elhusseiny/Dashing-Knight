extends PanelContainer

@export var player: PlayerCube
@export var wave_manager: WaveManager
@export var title_label: Label
@export var save_name_button: Button
@export var change_name_button: Button
@export var play_button: Button
@export var name_row: HBoxContainer
@export var action_row: HBoxContainer
@export var score_label: Label
@export var name_input: LineEdit


func _ready():
	player.died.connect(_on_player_died)
	save_name_button.pressed.connect(_on_save_name_pressed)
	change_name_button.pressed.connect(_on_change_name_pressed)
	play_button.pressed.connect(_on_play_pressed)
	name_input.text_submitted.connect(func(_text): _on_save_name_pressed())
	if not LeaderboardManager.has_player_name():
		visible = true
		title_label.text = "Welcome! Please Enter Your Name"
		name_row.visible = true
		action_row.visible = false
		score_label.visible = false
		name_input.grab_focus()
		get_tree().paused = true
	else:
		visible = false

func _on_player_died():
	LeaderboardManager.record_run(wave_manager.current_wave)
	get_tree().paused = true
	visible = true
	title_label.text = "Game Over - Reached Wave %d" % wave_manager.current_wave
	name_row.visible = false
	action_row.visible = true
	change_name_button.visible = true
	play_button.visible = true
	_refresh_scores_text()
	score_label.visible = true
	
func _refresh_scores_text():
	var text: String = ""
	for i in range(LeaderboardManager.entries.size()):
		var entry: Dictionary = LeaderboardManager.entries[i]
		text += "%d. %s — Wave %d\n" % [i + 1, entry["name"], int(entry["wave"])]
	score_label.text = text

func _on_change_name_pressed():
	name_row.visible = true
	name_input.text = LeaderboardManager.player_name
	name_input.grab_focus()

func _on_save_name_pressed():
	var typed: String = name_input.text.strip_edges()
	if typed == "":
		return
	LeaderboardManager.set_player_name(typed)
	if wave_manager.current_wave == 0:
		visible = false
		get_tree().paused = false
		wave_manager.start_next_wave()
	else:
		name_row.visible = false
		action_row.visible = true

func _on_play_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()
	
