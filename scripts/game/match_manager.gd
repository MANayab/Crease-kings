extends RefCounted
class_name MatchManager
## Pure match rules. No Nodes, scenes, timers, input, or rendering dependencies.

const MATCH_OVERS := 3

enum MatchState {
	PRE_MATCH,
	BOWLING,
	BATTING,
	BALL_IN_PLAY,
	BALL_RESULT,
	INNINGS_BREAK,
	MATCH_END,
}

var state: MatchState = MatchState.PRE_MATCH
var config: MatchConfig
var innings_scores: Array[int] = [0, 0]
var innings_wickets: Array[int] = [0, 0]
var innings_legal_balls: Array[int] = [0, 0]
var innings_index: int = 0
var target: int = 0
var result_text: String = ""
var last_delivery: Dictionary = {}

func start_match(match_config: MatchConfig = null) -> void:
	config = match_config if match_config != null else MatchConfig.new()
	if not config.is_valid():
		config = MatchConfig.new()
	innings_scores = [0, 0]
	innings_wickets = [0, 0]
	innings_legal_balls = [0, 0]
	innings_index = 0
	target = 0
	result_text = ""
	last_delivery.clear()
	state = MatchState.BOWLING

func begin_batting() -> bool:
	if state != MatchState.BOWLING:
		return false
	state = MatchState.BATTING
	return true

func release_ball() -> bool:
	if state != MatchState.BATTING:
		return false
	state = MatchState.BALL_IN_PLAY
	return true

func resolve_ball(
	batter_runs: int = 0,
	is_wicket: bool = false,
	is_wide: bool = false,
	is_no_ball: bool = false,
	additional_extras: int = 0
) -> Dictionary:
	if state != MatchState.BALL_IN_PLAY or (is_wide and is_no_ball):
		return {}
	var runs: int = maxi(0, batter_runs)
	var extras: int = maxi(0, additional_extras)
	if is_wide or is_no_ball:
		extras += 1
	var legal: bool = not is_wide and not is_no_ball
	innings_scores[innings_index] += runs + extras
	if legal:
		innings_legal_balls[innings_index] += 1
	if is_wicket:
		innings_wickets[innings_index] += 1
	last_delivery = {
		"batter_runs": runs,
		"extras": extras,
		"total_runs": runs + extras,
		"wicket": is_wicket,
		"wide": is_wide,
		"no_ball": is_no_ball,
		"legal": legal,
	}
	state = MatchState.BALL_RESULT
	return last_delivery.duplicate(true)

func continue_after_result() -> MatchState:
	if state != MatchState.BALL_RESULT:
		return state
	if innings_index == 1 and innings_scores[1] >= target:
		_finish_match()
		return state
	if _innings_complete():
		if innings_index == 0:
			target = innings_scores[0] + 1
			state = MatchState.INNINGS_BREAK
		else:
			_finish_match()
	else:
		state = MatchState.BOWLING
	return state

func start_chase() -> bool:
	if state != MatchState.INNINGS_BREAK or innings_index != 0:
		return false
	innings_index = 1
	state = MatchState.BOWLING
	return true

func _innings_complete() -> bool:
	return (
		innings_legal_balls[innings_index] >= MATCH_OVERS * 6
		or innings_wickets[innings_index] >= config.wicket_limit
	)

func _finish_match() -> void:
	var first: int = innings_scores[0]
	var second: int = innings_scores[1]
	if second >= target:
		var wickets_left: int = maxi(0, config.wicket_limit - innings_wickets[1])
		result_text = "Team 2 wins by %d wickets." % wickets_left
	elif second == first:
		result_text = "Match tied."
	else:
		result_text = "Team 1 wins by %d runs." % (first - second)
	state = MatchState.MATCH_END

func get_current_score() -> int:
	return innings_scores[innings_index]

func get_current_wickets() -> int:
	return innings_wickets[innings_index]

func get_legal_balls() -> int:
	return innings_legal_balls[innings_index]

func get_overs_text() -> String:
	var balls: int = get_legal_balls()
	return "%d.%d" % [balls / 6, balls % 6]

func get_required_rate() -> float:
	if innings_index != 1 or state == MatchState.MATCH_END:
		return 0.0
	var balls_left: int = maxi(0, MATCH_OVERS * 6 - innings_legal_balls[1])
	if balls_left == 0:
		return 0.0
	return float(maxi(0, target - innings_scores[1])) * 6.0 / float(balls_left)
