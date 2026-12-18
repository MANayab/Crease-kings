extends SceneTree

const MatchRules = preload("res://scripts/game/match_manager.gd")
const MatchConfig = preload("res://scripts/game/match_config.gd")
const Bowling = preload("res://scripts/controllers/bowling_controller.gd")
const Batting = preload("res://scripts/controllers/batting_controller.gd")
const Opponent = preload("res://scripts/opponents/ai_opponent.gd")
const HudScene = preload("res://scenes/match_hud.tscn")
const BallModel = preload("res://scripts/physics/ball_physics.gd")

var last_outcome: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run_scripted_match")

func _capture_outcome(outcome: Dictionary) -> void:
	last_outcome = outcome.duplicate(true)

func _run_scripted_match() -> void:
	var manager = MatchRules.new()
	var config = MatchConfig.new()
	config.wicket_limit = 10
	var bowling = Bowling.new()
	var batting = Batting.new()
	var ai = Opponent.new()
	var hud = HudScene.instantiate()
	get_root().add_child(hud)
	batting.shot_resolved.connect(_capture_outcome)
	manager.start_match(config)
	ai.set_seed(60123)
	var user_batting_shots := 0
	var ai_batting_shots := 0
	for innings in range(2):
		if innings == 1:
			if not manager.start_chase():
				_fail("Could not enter chase innings")
				return
			hud.set_bowling_mode(false)
			hud.set_instruction("COMPUTER BOWLING • SWIPE OR TAP TO BAT")
		else:
			hud.set_bowling_mode(true)
		for ball_index in range(18):
			if not manager.begin_batting() or not manager.release_ball():
				_fail("Could not start scripted delivery %d/%d" % [innings + 1, ball_index + 1])
				return
			var plan: Dictionary
			if innings == 0:
				bowling.set_target(Vector2(0.0, 0.5))
				bowling.set_delivery(Bowling.DeliveryType.PACE, 27.0)
			else:
				plan = ai.choose_bowling_plan()
				bowling.set_ai_delivery(plan.target, Bowling.DeliveryType.PACE, float(plan.pace))
			var parameters: Dictionary = bowling.get_delivery_parameters(7000 + innings * 100 + ball_index)
			var flight: Dictionary = BallModel.simulate(parameters.release_position, parameters.release_velocity, float(parameters.spin), float(parameters.swing), int(parameters.seed))
			batting.begin_delivery(flight.samples, 0.0)
			var now := float(Time.get_ticks_msec())
			last_outcome.clear()
			if innings == 0:
				var ai_plan: Dictionary = ai.choose_batting_plan(now, bowling.pitch_target.x, bowling.pitch_target.y)
				batting.resolve_shot(now, Batting.ShotType.DRIVE, ai_plan.direction, 9000 + ball_index)
				ai_batting_shots += 1
			else:
				var press := InputEventScreenTouch.new()
				press.position = Vector2(640, 360)
				press.pressed = true
				batting._unhandled_input(press)
				var release := InputEventScreenTouch.new()
				release.position = Vector2(640, 310)
				release.pressed = false
				batting._unhandled_input(release)
				if batting.delivery_active:
					_fail("Scripted swipe did not produce a batting shot")
					return
				user_batting_shots += 1
			if last_outcome.is_empty():
				_fail("No batting outcome produced for innings %d ball %d" % [innings + 1, ball_index + 1])
				return
			manager.resolve_ball(int(last_outcome.runs), bool(last_outcome.wicket))
			manager.continue_after_result()
			if innings == 0 and manager.state == MatchRules.MatchState.INNINGS_BREAK:
				break
			if innings == 1 and manager.state == MatchRules.MatchState.MATCH_END:
				break
		hud.update_match_state(manager)
	if manager.state != MatchRules.MatchState.MATCH_END:
		_fail("Scripted match did not reach MATCH_END: %s" % MatchRules.MatchState.keys()[manager.state])
		return
	hud.show_result(manager.result_text)
	if not hud.get_node("SafeFrame/ResultOverlay").visible:
		_fail("Match result overlay did not become visible")
		return
	if ai_batting_shots != 18 or user_batting_shots != 18:
		_fail("Expected 18 AI batting shots and 18 user swipe shots; got %d and %d" % [ai_batting_shots, user_batting_shots])
		return
	print("SCRIPTED_FULL_MATCH_TESTS_PASSED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
