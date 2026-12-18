extends Node3D
class_name BowlingController
## Shared delivery setup for human touch input and the computer opponent.

signal target_changed(normalized_target: Vector2)
signal delivery_selected(delivery_type: String, pace: float)

enum DeliveryType { PACE, SPIN, SWING }

@export_range(12.0, 40.0, 0.5) var minimum_pace: float = 19.0
@export_range(12.0, 40.0, 0.5) var maximum_pace: float = 31.0

var pitch_target: Vector2 = Vector2(0.0, 0.55)
var delivery_type: DeliveryType = DeliveryType.PACE
var pace: float = 27.0
var touch_targeting_enabled: bool = true

func _unhandled_input(event: InputEvent) -> void:
	if not touch_targeting_enabled:
		return
	if event is InputEventScreenTouch and event.pressed:
		_update_target_from_screen(event.position)
	elif event is InputEventScreenDrag:
		_update_target_from_screen(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_update_target_from_screen(event.position)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_update_target_from_screen(event.position)

func _update_target_from_screen(screen_position: Vector2) -> void:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var normalized := Vector2(
		clampf((screen_position.x / viewport_size.x - 0.5) * 2.0, -1.0, 1.0),
		clampf(screen_position.y / viewport_size.y, 0.0, 1.0)
	)
	set_target(normalized)

func set_target(normalized_target: Vector2) -> void:
	pitch_target = Vector2(clampf(normalized_target.x, -1.0, 1.0), clampf(normalized_target.y, 0.0, 1.0))
	target_changed.emit(pitch_target)

func set_delivery(delivery: DeliveryType, selected_pace: float) -> void:
	delivery_type = delivery
	pace = clampf(selected_pace, minimum_pace, maximum_pace)
	delivery_selected.emit(DeliveryType.keys()[delivery_type], pace)

func set_ai_delivery(normalized_target: Vector2, delivery: DeliveryType, selected_pace: float) -> void:
	set_target(normalized_target)
	set_delivery(delivery, selected_pace)

func get_delivery_parameters(seed: int) -> Dictionary:
	var lane_offset: float = pitch_target.x * 0.72
	var length_offset: float = lerpf(-1.5, 2.5, pitch_target.y)
	var direction := Vector3(lane_offset * 0.12, lerpf(-0.28, -0.08, pitch_target.y), 1.0).normalized()
	var lateral_spin: float = 0.0
	var swing_deviation: float = 0.0
	match delivery_type:
		DeliveryType.SPIN:
			lateral_spin = 0.9
		DeliveryType.SWING:
			swing_deviation = 0.65
	return {
		"release_position": Vector3(0.0, 1.9, -15.0),
		"release_velocity": direction * pace,
		"spin": lateral_spin,
		"swing": swing_deviation,
		"seed": seed,
		"bounce_target": Vector3(lane_offset, 0.0, length_offset),
		"delivery_type": DeliveryType.keys()[delivery_type],
		"pace": pace,
	}
