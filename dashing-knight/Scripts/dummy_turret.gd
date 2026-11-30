class_name DummyTurret
extends Area2D

@export_group("Dummy Settings")
@export var max_hp: int = 1
## Turn this ON on a second dummy in the room to test your Armored Ricochet!
@export var is_armored: bool = false
@export var respawn_delay: float = 1.2
@export var impact_stop: float = 0.045

@export_group("References")
@export var visual_pivot: Node2D
@export var body_poly: Polygon2D
@export var collider: CollisionShape2D

var current_hp: int
var _base_color: Color


func _ready() -> void:
	current_hp = max_hp
	if body_poly:
		_base_color = Color(1.0, 0.75, 0.15) if is_armored else body_poly.color
		body_poly.color = _base_color


## Exact contract called by PlayerCube._on_dash_hitbox_area_entered()
func take_dash_hit(damage: int, _hit_dir: Vector2) -> Dictionary:
	# 1. Juicy Hitstop (brief 45ms freeze-frame so hits feel heavy)
	_trigger_hitstop(impact_stop)

	# 2. Screen Shake hook (if Main Camera has trigger_shake)
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam and cam.has_method("trigger_shake"):
		cam.trigger_shake(7.0)

	# 3. Armored Test Mode: deflects player backward without dying!
	if is_armored:
		_play_hit_flash( false )
		return {"killed": false, "armored_bounce": true}

	# 4. Normal / Lethal Hit: cube slices straight through & gets +1 dash charge!
	current_hp -= damage
	if current_hp <= 0:
		_die_and_respawn()
		return {"killed": true, "armored_bounce": false}
	else:
		_play_hit_flash( false )
		return {"killed": false, "armored_bounce": false}


func _play_hit_flash(lethal: bool) -> void:
	if not visual_pivot or not body_poly:
		return
	body_poly.color = Color.WHITE
	visual_pivot.scale = Vector2(1.4, 0.6) if not lethal else Vector2(1.6, 1.6)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(body_poly, "color", _base_color, 0.15)
	tw.tween_property(visual_pivot, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func _die_and_respawn() -> void:
	collider.set_deferred("disabled", true)
	if body_poly:
		body_poly.color = Color.WHITE

	# Quick pop-out shrink animation
	var tw: Tween = create_tween()
	tw.tween_property(visual_pivot, "scale", Vector2.ZERO, 0.1).set_ease(Tween.EASE_IN)
	await tw.finished
	visible = false

	# Wait, then pop right back into the Training Room so you can practice forever
	await get_tree().create_timer(respawn_delay).timeout
	current_hp = max_hp
	if body_poly:
		body_poly.color = _base_color
	visible = true
	visual_pivot.scale = Vector2.ZERO

	var pop_in: Tween = create_tween()
	pop_in.tween_property(visual_pivot, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	collider.set_deferred("disabled", false)


func _trigger_hitstop(duration_sec: float) -> void:
	Engine.time_scale = 0.05
	# ignore_time_scale = true ensures the timer still finishes while time_scale is frozen!
	await get_tree().create_timer(duration_sec, true, false, true).timeout
	Engine.time_scale = 1.0
