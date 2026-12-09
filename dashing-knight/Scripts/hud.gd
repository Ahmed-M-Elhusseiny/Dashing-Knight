class_name HUD
extends CanvasLayer

@export var player: PlayerCube
@export var wave_manager: WaveManager
@export var hp_label: Label
@export var charges_label: Label
@export var wave_label: Label
@export var cooldown_bar: ProgressBar

func _ready() -> void:
	if cooldown_bar:
		cooldown_bar.value = 1.0
	if player:
		player.cooldown_progressed.connect(_on_cooldown_progressed)
		player.hp_changed.connect(_on_hp_changed)
		player.charges_changed.connect(_on_charges_changed)
		_on_hp_changed(player.current_hp, player.max_hp)
		_on_charges_changed(player.current_charges, player.max_charges)
	if wave_manager:
		wave_manager.wave_started.connect(_on_wave_started)
		wave_manager.wave_cleared.connect(_on_wave_cleared)

func _on_hp_changed(current: int, maximum: int) -> void:
	hp_label.text = ("HP: %d / %d" % [current, maximum]) 

func _on_charges_changed(current: int, maximum: int) -> void:
	charges_label.text = ("Dashes: %d / %d" % [current, maximum]) 

func _on_wave_started(wave_number: int) -> void:
	wave_label.text = ("Wave: %d" % [wave_number]) 

func _on_wave_cleared(wave_number: int) -> void:
	wave_label.text = ("Wave: %d Cleared!" % [wave_number]) 

func _on_cooldown_progressed(ratio:float):
	if cooldown_bar:
		cooldown_bar.value = ratio
