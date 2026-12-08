class_name UpgradeMenu
extends PanelContainer

@export var player: PlayerCube
@export var wave_manager: WaveManager

@export_group("Buttons")
@export var button_1: Button
@export var button_2: Button
@export var button_3: Button

const UPGRADES: Array[Dictionary] = [{"id": "damage", "label": "+1 Dash damage"},
{"id": "max_hp", "label": "+1 Max HP"},
{"id": "full_heal", "label": "Fully heals the player!"},
{"id": "extra_charge", "label": "+1 Max dash charge"},
{"id": "cooldown", "label": " 15% less dash cooldown"},
{"id": "swift_dash", "label": "faster dashes that linger for longer"}]

var _current_choices: Array[String] = []

func _ready():
	visible = false
	if wave_manager:
		wave_manager.upgrade_phase_started.connect(_on_upgrade_phase_started)
	button_1.pressed.connect(_on_option_selected.bind(0))
	button_2.pressed.connect(_on_option_selected.bind(1))
	button_3.pressed.connect(_on_option_selected.bind(2))
	

func _on_upgrade_phase_started() -> void:
	var pool: Array[Dictionary] = UPGRADES.duplicate()
	pool.shuffle()
	_current_choices.clear()
	for i in range(3):
		_current_choices.append(pool[i]["id"])
	button_1.text = pool[0]["label"]
	button_2.text = pool[1]["label"]
	button_3.text = pool[2]["label"]
	visible = true
	get_tree().paused = true

func _on_option_selected(index:int) -> void:
	var chosen_id: String = _current_choices[index]
	if player:
		player.apply_upgrade(chosen_id)
	visible = false
	get_tree().paused = false
	if wave_manager:
		wave_manager.start_next_wave()
