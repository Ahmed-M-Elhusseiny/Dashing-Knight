extends Area2D

@export var projectile_scene: PackedScene
@export var target: Node2D
@export var muzzle: Marker2D
@export var fire_timer: Timer
@export var visual_pivot: Node2D
var aim_dir: Vector2 = Vector2.RIGHT

func _process(_delta: float) -> void:
	if not target:
		return
	aim_dir = (target.global_position - global_position).normalized()
	visual_pivot.rotation = aim_dir.angle()

func _ready() -> void:
	fire_timer.timeout.connect(_on_fire_timer_timedout)

func _on_fire_timer_timedout() -> void:
	var projectile: Projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.direction = aim_dir
	projectile.rotation = aim_dir.angle()
