class_name Projectile
extends Area2D

@export var speed:float = 500.0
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

func _on_area_entered(_area: Node2D):
	print("hit player!")
	queue_free()
