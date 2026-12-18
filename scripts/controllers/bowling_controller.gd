extends Node3D
class_name BowlingController
## Shared delivery setup for human touch input and the computer opponent.
signal target_changed(normalized_target: Vector2)
signal target_confirmed(normalized_target: Vector2)
signal delivery_selected(delivery_type: String, pace: float)
enum DeliveryType { PACE, SPIN, SWING }
const RELEASE_POSITION := Vector3(0.0, 1.9, -15.0)
const GRAVITY: float = 9.81
const BALL_RADIUS: float = 0.035
const TARGET_X_LIMIT: float = 4.5
const TARGET_Z_MIN: float = -12.0
const TARGET_Z_MAX: float = 12.0
@export_range(12.0, 40.0, 0.5) var minimum_pace: float = 19.0
@export_range(12.0, 40.0, 0.5) var maximum_pace: float = 31.0
var pitch_target: Vector2 = Vector2(0.0, 0.55)
var delivery_type: DeliveryType = DeliveryType.PACE
var pace: float = 27.0
var touch_targeting_enabled: bool = true
var aim_drag_active: bool = false

func _input(event: InputEvent) -> void:
	if not touch_targeting_enabled:
		aim_drag_active = false
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _is_over_interactive_hud_control(event.position):
				return
			aim_drag_active = true
			_update_target_from_screen(event.position, true)
		elif aim_drag_active:
			_update_target_from_screen(event.position, false)
			aim_drag_active = false
	elif event is InputEventScreenDrag and aim_drag_active:
		_update_target_from_screen(event.position, false)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _is_over_interactive_hud_control(event.position):
				return
			aim_drag_active = true
			_update_target_from_screen(event.position, true)
		elif aim_drag_active:
			_update_target_from_screen(event.position, false)
			aim_drag_active = false
	elif event is InputEventMouseMotion and aim_drag_active:
		_update_target_from_screen(event.position, false)

func _is_over_interactive_hud_control(screen_position: Vector2) -> bool:
	var hud: Node = get_parent().get_node_or_null("HUDLayer/MatchHUD")
	if hud == null:
		return false
	for node_path: NodePath in [
		"SafeFrame/BottomBar/Controls/DeliverySelector",
		"SafeFrame/BottomBar/Controls/PaceSlider",
		"SafeFrame/BottomBar/Controls/DebugGroup/DebugToggle",
		"SafeFrame/BottomBar/Controls/BowlButton",
		"SafeFrame/ResultOverlay/ResultCard/ResultContent/ReplayButton",
	]:
		var control := hud.get_node_or_null(node_path) as Control
		if control != null and control.is_visible_in_tree() and control.get_global_rect().has_point(screen_position):
			return true
	return false

func _update_target_from_screen(screen_position: Vector2, confirmed: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var pitch_point: Vector3 = project_touch_to_pitch(camera, screen_position)
	if not pitch_point.is_finite():
		return
	var normalized := Vector2(
		clampf(pitch_point.x / TARGET_X_LIMIT, -1.0, 1.0),
		clampf((pitch_point.z - TARGET_Z_MIN) / (TARGET_Z_MAX - TARGET_Z_MIN), 0.0, 1.0)
	)
	set_target(normalized)
	if confirmed:
		target_confirmed.emit(pitch_target)

static func project_touch_to_pitch(camera: Camera3D, screen_position: Vector2) -> Vector3:
	var ray_origin: Vector3 = camera.project_ray_origin(screen_position)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_position)
	var intersection: Variant = Plane(Vector3.UP, 0.08).intersects_ray(ray_origin, ray_direction)
	if intersection == null:
		return Vector3.INF
	var point: Vector3 = intersection
	point.x = clampf(point.x, -TARGET_X_LIMIT, TARGET_X_LIMIT)
	point.z = clampf(point.z, TARGET_Z_MIN, TARGET_Z_MAX)
	point.y = 0.08
	return point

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

func get_bounce_target() -> Vector3:
	var desired := Vector2(pitch_target.x * TARGET_X_LIMIT, lerpf(TARGET_Z_MIN, TARGET_Z_MAX, pitch_target.y))
	var release_ground := Vector2(RELEASE_POSITION.x, RELEASE_POSITION.z)
	var offset: Vector2 = desired - release_ground
	var max_time: float = sqrt(2.0 * (RELEASE_POSITION.y - BALL_RADIUS) / GRAVITY)
	var max_distance: float = pace * max_time * 0.94
	if offset.length() > max_distance:
		desired = release_ground + offset.normalized() * max_distance
		set_target(Vector2(clampf(desired.x / TARGET_X_LIMIT, -1.0, 1.0), clampf((desired.y - TARGET_Z_MIN) / (TARGET_Z_MAX - TARGET_Z_MIN), 0.0, 1.0)))
	return Vector3(desired.x, 0.0, desired.y)

func _solve_flight_time(horizontal_distance: float) -> float:
	var maximum_time: float = sqrt(2.0 * (RELEASE_POSITION.y - BALL_RADIUS) / GRAVITY)
	var low: float = 0.05
	var high: float = maximum_time
	for _iteration in range(48):
		var candidate: float = (low + high) * 0.5
		var vertical_speed: float = (BALL_RADIUS - RELEASE_POSITION.y + 0.5 * GRAVITY * candidate * candidate) / candidate
		var total_speed: float = Vector2(horizontal_distance / candidate, vertical_speed).length()
		if total_speed > pace:
			low = candidate
		else:
			high = candidate
	return (low + high) * 0.5

func get_delivery_parameters(seed: int) -> Dictionary:
	var bounce_target: Vector3 = get_bounce_target()
	var horizontal_delta := Vector2(bounce_target.x - RELEASE_POSITION.x, bounce_target.z - RELEASE_POSITION.z)
	var flight_time: float = _solve_flight_time(horizontal_delta.length())
	var vertical_speed: float = (BALL_RADIUS - RELEASE_POSITION.y + 0.5 * GRAVITY * flight_time * flight_time) / flight_time
	var horizontal_velocity: Vector2 = horizontal_delta / flight_time
	var lateral_spin: float = 0.0
	var swing_deviation: float = 0.0
	match delivery_type:
		DeliveryType.SPIN:
			lateral_spin = 0.9
		DeliveryType.SWING:
			swing_deviation = 0.65
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var seeded_deviation: float = rng.randf_range(-0.012, 0.012)
	horizontal_velocity.x -= 0.5 * (swing_deviation * 0.42 + seeded_deviation) * flight_time
	return {
		"release_position": RELEASE_POSITION,
		"release_velocity": Vector3(horizontal_velocity.x, vertical_speed, horizontal_velocity.y),
		"spin": lateral_spin,
		"swing": swing_deviation,
		"seed": seed,
		"bounce_target": bounce_target,
		"delivery_type": DeliveryType.keys()[delivery_type],
		"pace": pace,
	}
