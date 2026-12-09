class_name Turret
extends Area2D

@export var max_hp: int = 1
@export var projectile_scene: PackedScene
@export var target: Node2D
@export var muzzle: Marker2D
@export var fire_timer: Timer
@export var visual_pivot: Node2D
@export var death_burst_scene: PackedScene
var _hit_tween: Tween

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
		if death_burst_scene:
			var burst : Node2D = death_burst_scene.instantiate()
			burst.global_position = global_position
			get_parent().add_child(burst)
		queue_free()
		return {"killed": true, "armored_bounce": false}
	else:
		if visual_pivot:
			if _hit_tween:
				_hit_tween.kill()
			visual_pivot.modulate = Color(3.0, 3.0, 3.0, 1.0)
			visual_pivot.scale = Vector2(1.35, 0.75)
			_hit_tween = create_tween().set_parallel(true)
			_hit_tween.tween_property(visual_pivot, "modulate", Color.WHITE, 0.12)
			_hit_tween.tween_property(visual_pivot, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return {"killed": false, "armored_bounce": false}
	
