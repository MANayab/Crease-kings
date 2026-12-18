extends OpponentController
class_name AIOpponent
## Seeded decision-making. Difficulty changes execution accuracy, never match rules.

var rng := RandomNumberGenerator.new()

func set_seed(seed: int) -> void:
	rng.seed = seed

func choose_bowling_plan() -> Dictionary:
	var line_error: float = _line_length_error()
	var length_error: float = _line_length_error()
	# Keep AI deliveries within a playable batting line. Difficulty still affects
	# execution error, but no computer ball should be sent several metres wide.
	var line_target: float = rng.randf_range(-0.22, 0.22) + line_error * 0.45
	var target := Vector2(
		clampf(line_target, -0.32, 0.32),
		clampf(rng.randf_range(0.28, 0.78) + length_error, 0.0, 1.0)
	)
	var delivery_type: String = "PACE"
	var roll: float = rng.randf()
	if roll > 0.72:
		delivery_type = "SPIN"
	elif roll > 0.48:
		delivery_type = "SWING"
	var pace: float = rng.randf_range(20.0, 30.0)
	return {
		"target": target,
		"delivery_type": delivery_type,
		"pace": pace,
	}

func choose_batting_plan(
	expected_contact_time_ms: float,
	ball_line: float,
	ball_length: float
) -> Dictionary:
	var shot: String = "DRIVE"
	var selection_roll: float = rng.randf()
	if selection_roll < _defensive_choice_chance():
		shot = "DEFEND"
	elif ball_line > 0.28:
		shot = "CUT"
	elif ball_length > 0.62 and selection_roll > 0.68:
		shot = "LOFT"
	elif ball_length < 0.32:
		shot = "DRIVE"
	elif selection_roll > 0.84:
		shot = "LOFT"
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	var timing_offset: float = rng.randf_range(-_timing_error_ms(), _timing_error_ms())
	return {
		"shot_type": shot,
		"direction": Vector2(side * rng.randf_range(0.1, 0.9), 1.0).normalized(),
		"action_time_ms": expected_contact_time_ms + timing_offset,
		"timing_offset_ms": timing_offset,
	}

func _timing_error_ms() -> float:
	match difficulty:
		Difficulty.EASY:
			return 185.0
		Difficulty.MEDIUM:
			return 105.0
		Difficulty.HARD:
			return 52.0
	return 105.0

func _line_length_error() -> float:
	match difficulty:
		Difficulty.EASY:
			return rng.randf_range(-0.34, 0.34)
		Difficulty.MEDIUM:
			return rng.randf_range(-0.18, 0.18)
		Difficulty.HARD:
			return rng.randf_range(-0.08, 0.08)
	return 0.18

func _defensive_choice_chance() -> float:
	match difficulty:
		Difficulty.EASY:
			return 0.38
		Difficulty.MEDIUM:
			return 0.25
		Difficulty.HARD:
			return 0.16
	return 0.25
