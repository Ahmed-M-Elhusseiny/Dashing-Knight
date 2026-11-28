extends Control

@export var input_controller: InputController

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not input_controller or not input_controller.is_touch_aiming():
		return

	var origin: Vector2 = input_controller.get_touch_origin()
	var knob: Vector2 = input_controller.get_touch_knob_position()
	var max_r: float = input_controller.touch_max_radius_px

	# Outer faint ring + tether line + solid inner thumb dot
	draw_arc(origin, max_r, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 2.0, true)
	draw_line(origin, knob, Color(1, 1, 1, 0.4), 2.0, true)
	draw_circle(knob, 14.0, Color(1, 1, 1, 0.75))
