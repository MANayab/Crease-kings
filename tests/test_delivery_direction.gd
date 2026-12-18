extends SceneTree

const Bowling = preload("res://scripts/controllers/bowling_controller.gd")
const BallModel = preload("res://scripts/physics/ball_physics.gd")

func _initialize() -> void:
	var bowling = Bowling.new()
	bowling.set_target(Vector2(0.35, 0.55))
	var parameters: Dictionary = bowling.get_delivery_parameters(9921)
	var flight: Dictionary = BallModel.simulate(
		parameters.release_position,
		parameters.release_velocity,
		float(parameters.spin),
		float(parameters.swing),
		int(parameters.seed)
	)
	var samples: Array[Vector3] = flight.samples
	var bounce_point := Vector3.INF
	for index: int in range(1, samples.size()):
		if samples[index].y <= BallModel.BALL_RADIUS + 0.0001 and samples[index - 1].y > BallModel.BALL_RADIUS:
			bounce_point = samples[index]
			break
	if not bounce_point.is_finite():
		push_error("Delivery never bounced")
		quit(1)
		return
	var target: Vector3 = parameters.bounce_target
	var distance: float = Vector2(bounce_point.x - target.x, bounce_point.z - target.z).length()
	if distance > 0.5:
		push_error("Bounce missed aimed point by %.3fm (target=%s actual=%s)" % [distance, target, bounce_point])
		quit(1)
		return
	if float(flight.final_position.z) <= 11.0:
		push_error("Delivery did not travel through to the batter's stumps end: %s" % flight.final_position)
		quit(1)
		return
	print("DELIVERY_DIRECTION_TESTS_PASSED")
	quit(0)
