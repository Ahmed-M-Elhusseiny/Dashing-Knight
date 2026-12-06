class_name Projectile
extends Area2D

@export var speed:float = 500.0
@export var damage: int = 1
var direction: Vector2 = Vector2.RIGHT
var _lifetime: float = 5.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta:float) -> void:
	global_position += direction * speed * delta
	
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()

func _on_body_entered(_body: Node2D):
	queue_free()

func _on_area_entered(area: Area2D):
	var target: Node = area.get_parent()
	if target and target.has_method("take_hit"):
		target.take_hit(damage, direction)
	print("hit player!")
	queue_free()
	
