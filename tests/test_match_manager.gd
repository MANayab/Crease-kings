extends SceneTree

const MatchRules = preload("res://scripts/game/match_manager.gd")
const MatchRulesConfig = preload("res://scripts/game/match_config.gd")

func _initialize() -> void:
	_test_extras_do_not_consume_legal_balls()
	_test_three_over_innings_and_tie()
	_test_target_chase()
	_test_ten_wicket_configuration()
	print("MATCH_RULES_TESTS_PASSED")
	quit(0)

func _play_delivery(manager: RefCounted, runs: int, wicket: bool = false, wide: bool = false, no_ball: bool = false) -> void:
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
	assert(manager.target == 1)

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
	for _i in range(9):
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
