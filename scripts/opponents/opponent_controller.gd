extends RefCounted
class_name OpponentController
## Shared contract for computer-controlled players.

enum Difficulty { EASY, MEDIUM, HARD }

var difficulty: Difficulty = Difficulty.MEDIUM

func set_difficulty(value: Difficulty) -> void:
	difficulty = value

func choose_bowling_plan() -> Dictionary:
	return {}

func choose_batting_plan(_expected_contact_time_ms: float, _ball_line: float, _ball_length: float) -> Dictionary:
	return {}
