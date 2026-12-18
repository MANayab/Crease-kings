extends SceneTree

const MatchRules = preload("res://scripts/game/match_manager.gd")
const MatchRulesConfig = preload("res://scripts/game/match_config.gd")
const BallModel = preload("res://scripts/physics/ball_physics.gd")

func _initialize() -> void:
	_test_extras_do_not_consume_legal_balls()
	_test_three_over_innings_and_tie()
	_test_target_chase()
	_test_ten_wicket_configuration()
	_test_seeded_ball_trajectory()
	print("MATCH_RULES_TESTS_PASSED")
	quit(0)

func _play_delivery(manager, runs: int, wicket: bool = false, wide: bool = false, no_ball: bool = false) -> void:
	assert(manager.begin_batting())
	assert(manager.release_ball())
	manager.resolve_ball(runs, wicket, wide, no_ball)
	manager.continue_after_result()

func _test_extras_do_not_consume_legal_balls() -> void:
	var manager = MatchRules.new()
	manager.start_match()
	_play_delivery(manager, 0, false, true, false)
	_play_delivery(manager, 0, false, false, true)
	assert(manager.get_legal_balls() == 0)
	assert(manager.get_current_score() == 2)
	for _i in range(18):
		_play_delivery(manager, 0)
	assert(manager.state == MatchRules.MatchState.INNINGS_BREAK)
	assert(manager.get_legal_balls() == 18)
	assert(manager.target == 3)

func _test_three_over_innings_and_tie() -> void:
	var manager = MatchRules.new()
	manager.start_match()
	for _i in range(18):
		_play_delivery(manager, 1)
	assert(manager.state == MatchRules.MatchState.INNINGS_BREAK)
	assert(manager.target == 19)
	assert(manager.start_chase())
	for _i in range(18):
		_play_delivery(manager, 1)
	assert(manager.state == MatchRules.MatchState.MATCH_END)
	assert(manager.result_text == "Match tied.")

func _test_target_chase() -> void:
	var manager = MatchRules.new()
	manager.start_match()
	for _i in range(18):
		_play_delivery(manager, 1)
	assert(manager.start_chase())
	for _i in range(10):
		_play_delivery(manager, 2)
	assert(manager.state == MatchRules.MatchState.MATCH_END)
	assert(manager.result_text == "Team 2 wins by 2 wickets.")

func _test_ten_wicket_configuration() -> void:
	var config = MatchRulesConfig.new()
	config.wicket_limit = 10
	var manager = MatchRules.new()
	manager.start_match(config)
	for _i in range(10):
		_play_delivery(manager, 0, true)
	assert(manager.state == MatchRules.MatchState.INNINGS_BREAK)
	assert(manager.get_current_wickets() == 10)

func _test_seeded_ball_trajectory() -> void:
	var release_position := Vector3(0.0, 1.9, -15.0)
	var release_velocity := Vector3(1.2, -3.0, 26.0)
	var first: Dictionary = BallModel.simulate(release_position, release_velocity, 0.35, 0.4, 731)
	var repeated: Dictionary = BallModel.simulate(release_position, release_velocity, 0.35, 0.4, 731)
	var different_seed: Dictionary = BallModel.simulate(release_position, release_velocity, 0.35, 0.4, 732)
	assert(first["samples"] == repeated["samples"])
	assert(first["samples"] != different_seed["samples"])
