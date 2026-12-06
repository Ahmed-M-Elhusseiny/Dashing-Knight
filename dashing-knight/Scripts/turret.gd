class_name Turret
extends Area2D

@export var max_hp: int = 1
@export var projectile_scene: PackedScene
@export var target: Node2D
@export var muzzle: Marker2D
@export var fire_timer: Timer
@export var visual_pivot: Node2D
var aim_dir: Vector2 = Vector2.RIGHT
var current_hp: int

func _process(_delta: float) -> void:
	if not target:
		return
	aim_dir = (target.global_position - global_position).normalized()
	visual_pivot.rotation = aim_dir.angle()

func _ready() -> void:
	fire_timer.timeout.connect(_on_fire_timer_timedout)
	current_hp = max_hp
	if not target:
		target = get_tree().get_first_node_in_group("player")

func _on_fire_timer_timedout() -> void:
	if not target:
		return
	var projectile: Projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.direction = aim_dir
	projectile.rotation = aim_dir.angle()

func take_dash_hit(damage: int, _hit_dir: Vector2) -> Dictionary:
	current_hp -= damage
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam and cam.has_method("trigger_shake"):
		cam.trigger_shake(7.0)
	
	if current_hp <= 0:
		queue_free()
		return {"killed": true, "armored_bounce": false}
	else:
		return {"killed": false, "armored_bounce": false}
