class_name PlayerCube
extends CharacterBody2D

signal charges_changed(current: int, maximum: int)
signal dashed()
signal hp_changed(current: int, maximum:int)
signal died()
signal cooldown_progressed(ratio:float)

@export_group("Health")
@export var max_hp: int = 3
var current_hp: int

@export_group("References")
@export var input_controller: InputController
@export var visual_pivot: Node2D
@export var aim_indicator: CanvasItem
@export var dash_hitbox: Area2D
@export var hurtbox_collider: CollisionShape2D

@export_group("Dash & Drift Stats")
@export var dash_speed: float = 1150.0
@export var dash_duration: float = 0.14
## Speed preserved right as the active dash finishes so you glide smoothly
@export var exit_drift_speed: float = 260.0
## Lower = longer icy slide; Higher = tighter stop
@export var drift_friction: float = 650.0
@export var dash_damage: int = 1
@export var dash_linger_duration: float = 0.08

@export_group("Dash Charges")
@export var max_charges: int = 2
@export var charge_cooldown: float = 0.85

@export_group("Armored Bounce (Future-Proof)")
@export var bounce_speed: float = 520.0

var current_charges: int
var is_dashing: bool = false

var _dash_timer: float = 0.0
var _linger_timer: float = 0.0
var _recharge_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
# Tracks targets already hit during THIS single dash so piercing doesn't hit 1 turret 8 times
var _pierced_targets_this_dash: Array[Node] = []


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	current_charges = max_charges
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	_set_dash_combat_state(false)
	dash_hitbox.area_entered.connect(_on_dash_hitbox_area_entered)
	charges_changed.emit(current_charges, max_charges)


func _physics_process(delta: float) -> void:
	# 1. Read cross-platform inputs
	input_controller.update_inputs(global_position)
	var aim_dir: Vector2 = input_controller.aim_direction

	# Rotate aim pointer smoothly toward target angle when not mid-dash
	if aim_indicator and not is_dashing:
		aim_indicator.rotation = aim_dir.angle()

	# 2. Trigger Dash
	if input_controller.dash_just_pressed and current_charges > 0:
		_start_dash(aim_dir)

	# 3. Handle Active Dash vs. Post-Dash Arcade Drift
	if is_dashing:
		velocity = _dash_dir * dash_speed

	else:
		# Smooth top-down ice/arcade deceleration
		velocity = velocity.move_toward(Vector2.ZERO, drift_friction * delta)
		_handle_recharge(delta)

	# 4. Recover visual squash-and-stretch back to (1, 1)
	if visual_pivot:
		visual_pivot.scale = visual_pivot.scale.lerp(Vector2.ONE, 18.0 * delta)
		visual_pivot.skew = lerpf(visual_pivot.skew, 0.0, 18.0 * delta)

	move_and_slide()
	if is_dashing:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_end_dash()
	elif _linger_timer > 0.0:
		_linger_timer -= delta
		if _linger_timer <= 0.0:
			_set_dash_combat_state(false)

	# Optional: If dashing straight into a SOLID WALL, slide or bounce cleanly instead of sticking
	if is_dashing and get_slide_collision_count() > 0:
		var wall_normal: Vector2 = get_slide_collision(0).get_normal()
		# Only cancel dash if hitting a wall nearly head-on
		if _dash_dir.dot(wall_normal) < -0.65:
			trigger_armored_bounce(wall_normal)


func _start_dash(dir: Vector2) -> void:
	is_dashing = true
	_dash_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	_dash_timer = dash_duration
	_pierced_targets_this_dash.clear()
	_linger_timer = 0.0

	current_charges -= 1
	charges_changed.emit(current_charges, max_charges)
	cooldown_progressed.emit(clampf(_recharge_timer/charge_cooldown, 0.0, 1.0))

	_set_dash_combat_state(true)

	# Snap cube rotation to dash angle + apply juicy stretch!
	if visual_pivot:
		visual_pivot.rotation = _dash_dir.angle()
		visual_pivot.scale = Vector2(1.45, 0.65)
	if aim_indicator:
		aim_indicator.rotation = 0.0 # Keep aligned with stretched body during dash

	dashed.emit()


func _end_dash() -> void:
	is_dashing = false
	_linger_timer = dash_linger_duration
	# Bleed high burst speed down into controllable top-down drift
	velocity = _dash_dir * exit_drift_speed
	if visual_pivot:
		visual_pivot.rotation = 0.0
		visual_pivot.scale = Vector2(0.85, 1.15) # Subtle settle squash


func _handle_recharge(delta: float) -> void:
	if current_charges < max_charges:
		_recharge_timer += delta
		if _recharge_timer >= charge_cooldown:
			_recharge_timer = 0.0
			refund_dash_charge(1)
		if current_charges >= max_charges:
			cooldown_progressed.emit(1.0)
		else:
			cooldown_progressed.emit(clampf(_recharge_timer / charge_cooldown, 0.0, 1.0))
	else:
		_recharge_timer = 0.0
		cooldown_progressed.emit(1.0)


func refund_dash_charge(amount: int = 1) -> void:
	var prev: int = current_charges
	current_charges = mini(current_charges + amount, max_charges)
	if current_charges != prev:
		charges_changed.emit(current_charges, max_charges)


## Toggle Hitbox ON + I-Frames (Hurtbox OFF) during active dash
func _set_dash_combat_state(active: bool) -> void:
	dash_hitbox.set_deferred("monitoring", active)
	if hurtbox_collider:
		hurtbox_collider.set_deferred("disabled", active)


func _on_dash_hitbox_area_entered(area: Area2D) -> void:
	if not is_dashing and _linger_timer <= 0.0:
		return
	
	var target: Node = area
	if target in _pierced_targets_this_dash:
		return
	_pierced_targets_this_dash.append(target)

	# Duck-typed combat contract for Dummy & Live Turrets:
	# take_dash_hit(damage, hit_dir) -> returns Dictionary {"killed": bool, "armored_bounce": bool}
	if area.has_method("take_dash_hit"):
		var result: Dictionary = area.take_dash_hit(dash_damage, _dash_dir)

		if result.get("killed", false):
			refund_dash_charge(1)

		if result.get("armored_bounce", false):
			var normal: Vector2 = (global_position - area.global_position).normalized()
			trigger_armored_bounce(normal)


## Ready-to-use hook whenever an armored turret, shield, or head-on wall deflects your dash!
func trigger_armored_bounce(surface_normal: Vector2) -> void:
	is_dashing = false
	_set_dash_combat_state(false)
	_linger_timer = 0.0
	var reflect_dir: Vector2 = _dash_dir.bounce(surface_normal).normalized()
	velocity = reflect_dir * bounce_speed
	if visual_pivot:
		visual_pivot.rotation = 0.0
		visual_pivot.scale = Vector2(0.65, 1.35) # Impact squish!

func take_hit(damage: int, direction: Vector2 = Vector2.ZERO) -> void:
	if is_dashing:
		return
	if _linger_timer > 0.0:
		return
	if current_hp <= 0:
		return
	current_hp = maxi(current_hp - damage, 0)
	hp_changed.emit(current_hp, max_hp)
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam and cam.has_method("trigger_shake"):
		cam.trigger_shake(7.0)
	if visual_pivot:
		visual_pivot.scale = Vector2(2.35, 1.65)
		visual_pivot.skew = direction.x
	if current_hp <= 0:
		died.emit()


func apply_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"damage":
			dash_damage += 1
		"max_hp":
			current_hp += 1
			max_hp += 1
			hp_changed.emit(current_hp, max_hp)
		"full_heal":
			current_hp = max_hp
			hp_changed.emit(current_hp, max_hp)
		"extra_charge":
			max_charges += 1
			refund_dash_charge(1)
			charges_changed.emit(current_charges, max_charges)
		"cooldown":
			#charge_cooldown *= 0.95
			charge_cooldown = maxf(charge_cooldown * 0.85, 0.15)
		"swift_dash":
			dash_speed += 150.0
			dash_linger_duration += 0.02
		_:
			push_warning("Unknown upgrade: " + upgrade_id)
