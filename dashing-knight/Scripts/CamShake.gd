extends Camera2D

var _shake_strength: float = 0.0
@export var shake_decay: float = 22.0

func trigger_shake(strength: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)

func _process(delta: float) -> void:
	if _shake_strength > 0.01:
		offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
		_shake_strength = move_toward(_shake_strength, 0.0, shake_decay * delta)
	else:
		offset = Vector2.ZERO
