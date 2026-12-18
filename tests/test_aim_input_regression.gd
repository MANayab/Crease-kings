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
	var touch_position := Vector2(get_root().size.x * 0.68, get_root().size.y * 0.56)
	bowling._unhandled_input(_screen_touch(touch_position, true))
	var after_touch: Vector2 = bowling.pitch_target
	if after_touch.distance_to(original) < 0.04:
		failures.append("Screen touch did not change the selected aim")
	bowling._unhandled_input(_screen_drag(touch_position + Vector2(-95.0, 42.0)))
	if bowling.pitch_target.distance_to(after_touch) < 0.04:
		failures.append("Screen drag did not update the selected aim")
	if match.get_node_or_null("Stadium3D/AimLine") == null:
		failures.append("Bowler-to-target aim line is missing")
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
