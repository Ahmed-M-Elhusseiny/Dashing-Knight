class_name InputController
extends Node

signal device_changed(new_mode: InputMode)

enum InputMode { KBM, CONTROLLER, TOUCH }

@export_group("Touch Tuning")
## Minimum drag distance in screen pixels before registering a new aim angle
@export var touch_deadzone_px: float = 14.0
## Maximum visual radius of the floating virtual joystick
@export var touch_max_radius_px: float = 65.0
## Screen X ratio dividing Left (Aim) vs Right (Dash). 0.5 = exact center split.
@export_range(0.3, 0.7) var split_screen_ratio: float = 0.5

# --- CLEAN OUTPUTS FOR YOUR PLAYER SCRIPT ---
var current_mode: InputMode = InputMode.KBM
var aim_direction: Vector2 = Vector2.RIGHT
var dash_just_pressed: bool = false

# Internal multi-touch state (tracked by finger index so both thumbs work simultaneously)
var _aim_touch_index: int = -1
var _aim_touch_origin: Vector2 = Vector2.ZERO
var _aim_touch_current: Vector2 = Vector2.ZERO
var _touch_dash_queued: bool = false


func _ready() -> void:
	if DisplayServer.is_touchscreen_available():
		_set_mode(InputMode.TOUCH)


func _unhandled_input(event: InputEvent) -> void:
	# 1. MOBILE MULTI-TOUCH (Left Half = Virtual Stick, Right Half = Tap to Dash)
	if event is InputEventScreenTouch:
		_set_mode(InputMode.TOUCH)
		var split_x: float = get_viewport().get_visible_rect().size.x * split_screen_ratio

		if event.pressed:
			# Left half claims the aiming thumb (if not already held)
			if event.position.x < split_x and _aim_touch_index == -1:
				_aim_touch_index = event.index
				_aim_touch_origin = event.position
				_aim_touch_current = event.position
			# Right half triggers an instant dash!
			elif event.position.x >= split_x:
				_touch_dash_queued = true
		else:
			# Finger lifted: release virtual stick if it was the aiming thumb
			if event.index == _aim_touch_index:
				_aim_touch_index = -1

	elif event is InputEventScreenDrag:
		if event.index == _aim_touch_index:
			_aim_touch_current = event.position
			var drag_vec: Vector2 = _aim_touch_current - _aim_touch_origin

			# Optional dynamic stick anchor: pulls origin along if thumb drags way past max radius
			if drag_vec.length() > touch_max_radius_px:
				_aim_touch_origin = _aim_touch_current - drag_vec.normalized() * touch_max_radius_px
				drag_vec = _aim_touch_current - _aim_touch_origin

			if drag_vec.length() >= touch_deadzone_px:
				aim_direction = drag_vec.normalized()

	# 2. CONTROLLER AUTO-DETECTION
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > 0.25:
			_set_mode(InputMode.CONTROLLER)
	elif event is InputEventJoypadButton and event.pressed:
		_set_mode(InputMode.CONTROLLER)

	# 3. KEYBOARD & MOUSE AUTO-DETECTION
	elif event is InputEventKey and event.pressed:
		_set_mode(InputMode.KBM)
	elif event is InputEventMouseMotion and event.velocity.length() > 15.0:
		_set_mode(InputMode.KBM)
	elif event is InputEventMouseButton and event.pressed:
		_set_mode(InputMode.KBM)


## Call this ONCE per physics frame from PlayerCube._physics_process()
## Passing player_global_pos lets KBM calculate exact world-space cursor angle.
func update_inputs(player_global_pos: Vector2) -> void:
	dash_just_pressed = false

	match current_mode:
		InputMode.KBM:
			var mouse_delta: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_mouse_position() - player_global_pos
			if mouse_delta.length_squared() > 4.0:
				aim_direction = mouse_delta.normalized()
			dash_just_pressed = Input.is_action_just_pressed("dash")

		InputMode.CONTROLLER:
			var stick_vec: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
			# Only overwrite aim_direction when stick is outside deadzone so releasing stick keeps last angle!
			if stick_vec.length_squared() > 0.04:
				aim_direction = stick_vec.normalized()
			dash_just_pressed = Input.is_action_just_pressed("dash")

		InputMode.TOUCH:
			dash_just_pressed = _touch_dash_queued
			_touch_dash_queued = false


## Helper for UI overlay to draw the floating touch joystick cleanly
func is_touch_aiming() -> bool:
	return current_mode == InputMode.TOUCH and _aim_touch_index != -1

func get_touch_origin() -> Vector2:
	return _aim_touch_origin

func get_touch_knob_position() -> Vector2:
	var offset: Vector2 = _aim_touch_current - _aim_touch_origin
	return _aim_touch_origin + offset.limit_length(touch_max_radius_px)


func _set_mode(new_mode: InputMode) -> void:
	if current_mode != new_mode:
		current_mode = new_mode
		device_changed.emit(current_mode)
