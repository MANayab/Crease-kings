extends Node
class_name BattingController
## Converts touch gestures or AI timing into a physics-backed batting outcome.

signal timing_feedback(label: String)
signal shot_resolved(outcome: Dictionary)

enum TimingWindow { EARLY, GOOD, PERFECT, LATE }
enum ShotType { DEFEND, DRIVE, LOFT, CUT }

const PERFECT_WINDOW_MS: float = 45.0
const GOOD_WINDOW_MS: float = 105.0
const MISS_WINDOW_MS: float = 190.0
const BATTER_CONTACT_Z: float = 10.5

var ball_trajectory: Array[Vector3] = []
var expected_contact_time_ms: float = 0.0
var delivery_active: bool = false
var touch_start_position: Vector2 = Vector2.ZERO
var touch_start_time_ms: float = 0.0
var boundary_radius: float = 33.0

func begin_delivery(trajectory: Array[Vector3], contact_delay_ms: float) -> void:
	ball_trajectory = trajectory.duplicate()
	expected_contact_time_ms = float(Time.get_ticks_msec()) + maxf(0.0, contact_delay_ms)
	delivery_active = not ball_trajectory.is_empty()

func _input(event: InputEvent) -> void:
	if not delivery_active:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start_position = event.position
			touch_start_time_ms = float(Time.get_ticks_msec())
		else:
			_resolve_gesture(event.position, float(Time.get_ticks_msec()))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			touch_start_position = event.position
			touch_start_time_ms = float(Time.get_ticks_msec())
		else:
			_resolve_gesture(event.position, float(Time.get_ticks_msec()))

func _resolve_gesture(end_position: Vector2, action_time_ms: float) -> void:
	var swipe: Vector2 = end_position - touch_start_position
	var shot: ShotType = _shot_from_swipe(swipe)
	var direction := Vector2(clampf(swipe.x / 180.0, -1.0, 1.0), 1.0)
	if swipe.length() < 35.0:
		direction = Vector2(0.0, 1.0)
	resolve_shot(action_time_ms, shot, direction, int(action_time_ms))

func _shot_from_swipe(swipe: Vector2) -> ShotType:
	if swipe.length() < 35.0:
		return ShotType.DEFEND
	if swipe.y < -65.0:
		return ShotType.LOFT
	if absf(swipe.x) > absf(swipe.y) * 1.15:
		return ShotType.CUT
	if swipe.y > 65.0:
		return ShotType.DEFEND
	return ShotType.DRIVE

func resolve_shot(
	action_time_ms: float,
	shot_type: ShotType,
	direction: Vector2,
	seed: int
) -> Dictionary:
	if not delivery_active or ball_trajectory.is_empty():
		return {}
	var delta_ms: float = action_time_ms - expected_contact_time_ms
	var timing: TimingWindow
	var quality: float
	if absf(delta_ms) <= PERFECT_WINDOW_MS:
		timing = TimingWindow.PERFECT
		quality = 1.0
	elif absf(delta_ms) <= GOOD_WINDOW_MS:
		timing = TimingWindow.GOOD
		quality = 0.78
	elif delta_ms < -GOOD_WINDOW_MS:
		timing = TimingWindow.EARLY
		quality = 0.38 if delta_ms >= -MISS_WINDOW_MS else 0.18
	else:
		timing = TimingWindow.LATE
		quality = 0.34 if delta_ms <= MISS_WINDOW_MS else 0.15
	var timing_name: String = TimingWindow.keys()[timing]
	timing_feedback.emit(timing_name.capitalize())

	var contact_index: int = 0
	var closest_distance: float = 1.0e20
	for index in range(ball_trajectory.size()):
		var candidate_distance: float = absf(ball_trajectory[index].z - BATTER_CONTACT_Z)
		if candidate_distance < closest_distance:
			closest_distance = candidate_distance
			contact_index = index
	var contact: Vector3 = ball_trajectory[contact_index]
	var aim: Vector2 = direction.normalized()
	if aim.length_squared() < 0.01:
		aim = Vector2(0.0, 1.0)
	var base_power: float = 6.0
	var lift: float = 1.4
	match shot_type:
		ShotType.DEFEND:
			base_power = 5.5
			lift = 1.1
		ShotType.DRIVE:
			base_power = 19.0
			lift = 2.2
		ShotType.LOFT:
			base_power = 25.0
			lift = 10.0
		ShotType.CUT:
			base_power = 17.0
			lift = 2.8
	var power: float = base_power * lerpf(0.42, 1.12, quality)
	var shot_velocity := Vector3(aim.x * power * 0.62, lift * lerpf(0.5, 1.15, quality), aim.y * power)
	var physics: Dictionary = BallPhysics.simulate_batted_ball(contact, shot_velocity, seed, boundary_radius)
	var wicket: bool = false
	var runs: int = 0
	var caught: bool = bool(physics.catchable) and shot_type == ShotType.LOFT
	if caught:
		wicket = true
	elif quality < 0.24 and shot_type != ShotType.DEFEND:
		wicket = true
	elif bool(physics.boundary):
		runs = 4 if physics.boundary_type == "FOUR" else 6
	else:
		var distance: float = float(physics.distance)
		runs = clampi(int(floor(distance / 11.0)), 0, 3)
		if shot_type == ShotType.DEFEND:
			runs = mini(runs, 1)
	var outcome := {
		"timing": timing_name,
		"shot_type": ShotType.keys()[shot_type],
		"direction": aim,
		"runs": runs,
		"wicket": wicket,
		"caught": caught,
		"boundary": bool(physics.boundary),
		"boundary_type": str(physics.boundary_type),
		"physics": physics,
	}
	delivery_active = false
	shot_resolved.emit(outcome)
	return outcome
