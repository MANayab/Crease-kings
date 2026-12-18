extends SceneTree

const MatchScene = preload("res://scenes/match.tscn")
const MatchRules = preload("res://scripts/game/match_manager.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var session: Node3D = MatchScene.instantiate()
	get_root().add_child(session)
	await process_frame
	var manager: MatchManager = session.manager
	manager.innings_index = 1
	manager.target = 100
	manager.state = MatchRules.MatchState.BOWLING
	var bowling: BowlingController = session.get_node("BowlingController")
	session.call_deferred("_begin_next_delivery")
	await create_timer(1.8).timeout
	var batting: BattingController = session.get_node("BattingController")
	if not batting.delivery_active:
		_fail("Live player delivery auto-resolved before the player could swing")
		return
	var ball: MeshInstance3D = session.get_node("Stadium3D/BallVisual")
	if not ball.visible:
		_fail("Ball disappeared before the player completed a batting gesture")
		return
	if absf(ball.position.z - 10.5) > 1.0:
		_fail("Ball did not remain at the batter contact point: %s" % ball.position)
		return
	if absf(ball.position.x) > 1.5:
		_fail("AI delivery line is outside the batter's reachable contact area: %s" % ball.position)
		return
	var batting_camera: Camera3D = session.get_node("Stadium3D/GameplayCamera")
	if batting_camera.global_position.y > 3.8 or batting_camera.global_position.z > 20.0:
		_fail("Batting camera must be low and close behind the batter")
		return
	batting.expected_contact_time_ms = float(Time.get_ticks_msec())
	var press := InputEventScreenTouch.new()
	press.position = Vector2(640, 360)
	press.pressed = true
	batting._input(press)
	var release := InputEventScreenTouch.new()
	release.position = Vector2(640, 300)
	release.pressed = false
	batting._input(release)
	if batting.delivery_active:
		_fail("Live batting touch did not resolve a shot")
		return
	if manager.state != MatchRules.MatchState.BALL_RESULT:
		_fail("Player shot did not resolve through the live match session")
		return
	print("LIVE_BATTING_INPUT_TESTS_PASSED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
