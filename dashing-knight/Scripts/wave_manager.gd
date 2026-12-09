class_name WaveManager
extends Node

signal wave_started(wave_number: int)
signal wave_cleared(wave_number: int)
signal upgrade_phase_started()

@export var waves_per_upgrade: int = 1
@export var turret_scene: PackedScene
@export var player: Node2D
@export var spawn_area: Rect2 = Rect2(-490, -245, 980, 490)
@export var min_player_distance: float = 220.0
@export var wave_delay: float = 1.5

var current_wave: int = 0
var _enemies_alive: int = 0

func _ready() -> void:
	if LeaderboardManager.has_player_name():
		start_next_wave.call_deferred()


func start_next_wave() -> void:
	current_wave += 1
	wave_started.emit(current_wave)
	var count: int = 2 + current_wave 
	for _i in count:
		_spawn_turret()

func _get_safe_spawn_pos() -> Vector2:
	for attempt in range(20):
		var pos := Vector2(randf_range(spawn_area.position.x, spawn_area.end.x),randf_range(spawn_area.position.y, spawn_area.end.y))
		if (not player) or (pos.distance_to(player.global_position) >= min_player_distance):
			return pos
	return spawn_area.get_center()

func _spawn_turret() -> void:
	var turret: Turret = turret_scene.instantiate()
	turret.max_hp = 1 + (current_wave / 6)
	#turret.max_hp = 6
	get_tree().current_scene.add_child(turret)
	turret.global_position = _get_safe_spawn_pos()
	_enemies_alive += 1
	turret.tree_exited.connect(_on_enemy_died)
	if current_wave >= 15:
		_enemies_alive += 1

func _on_enemy_died() -> void:
	if not is_inside_tree(): return
	_enemies_alive -= 1
	if _enemies_alive <= 0:
		wave_cleared.emit(current_wave)
		if current_wave % waves_per_upgrade == 0:
			upgrade_phase_started.emit()
			return
		await get_tree().create_timer(wave_delay).timeout
		if not is_inside_tree(): return
		start_next_wave()
