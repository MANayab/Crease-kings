extends SceneTree

const Bowling = preload("res://scripts/controllers/bowling_controller.gd")
const StadiumScene = preload("res://scenes/stadium_3d.tscn")
const MatchScene = preload("res://scenes/match.tscn")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var match: Node3D = MatchScene.instantiate()
	get_root().add_child(match)
	await process_frame
	var stadium_view: StadiumView = match.get_node("Stadium3D")
	stadium_view.set_bowling_view(false)
	await process_frame
	var hud: Control = match.get_node("HUDLayer/MatchHUD")
	var bowling: Node = match.get_node("BowlingController")
	var camera: Camera3D = match.get_node("Stadium3D/GameplayCamera")
	if hud.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		failures.append("Full-screen HUD consumes aim pointer events")
	if hud.get_node("SafeFrame").mouse_filter != Control.MOUSE_FILTER_IGNORE:
		failures.append("SafeFrame consumes aim pointer events")
	if hud.get_node("SafeFrame/BottomBar").mouse_filter != Control.MOUSE_FILTER_IGNORE:
		failures.append("Bottom panel consumes pitch pointer events")
	var original: Vector2 = bowling.pitch_target
	var touch_position: Vector2 = camera.unproject_position(Vector3(1.5, 0.08, -3.0))
	var drag_position: Vector2 = camera.unproject_position(Vector3(-2.0, 0.08, 2.5))
	bowling._input(_screen_touch(touch_position, true))
	var after_touch: Vector2 = bowling.pitch_target
	if after_touch.distance_to(original) < 0.04:
		failures.append("Screen touch did not change the selected aim")
	bowling._input(_screen_drag(drag_position))
	if bowling.pitch_target.distance_to(after_touch) < 0.04:
		failures.append("Screen drag did not update the selected aim")
	if match.get_node_or_null("Stadium3D/AimLine") == null:
		failures.append("Bowler-to-target aim line is missing")
	var chosen_target: Vector2 = bowling.pitch_target
	bowling.set_delivery(Bowling.DeliveryType.PACE, 27.0)
	var delivery: Dictionary = bowling.get_delivery_parameters(1234)
	if bowling.pitch_target.distance_to(chosen_target) > 0.001:
		failures.append("BOWL changed the player's selected aim instead of preserving it")
	var delivered_target: Vector3 = delivery.bounce_target
	var displayed_target := Vector3(bowling.pitch_target.x * 4.5, 0.0, lerpf(-12.0, 12.0, bowling.pitch_target.y))
	if Vector2(delivered_target.x - displayed_target.x, delivered_target.z - displayed_target.z).length() > 0.02:
		failures.append("BOWL delivery target differs from selected and displayed aim")
	if failures.is_empty():
		print("AIM_INPUT_REGRESSION_TESTS_PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)

func _screen_touch(position: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.position = position
	event.pressed = pressed
	return event

func _screen_drag(position: Vector2) -> InputEventScreenDrag:
	var event := InputEventScreenDrag.new()
	event.position = position
	return event
