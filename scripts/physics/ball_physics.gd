extends RefCounted
class_name BallPhysics
## Deterministic fixed-step flight model. This class is independent of the scene tree.

const FIXED_STEP: float = 1.0 / 60.0
const GRAVITY: float = 9.81
const BALL_RADIUS: float = 0.035
const MAX_STEPS: int = 600

static func simulate(
	release_position: Vector3,
	release_velocity: Vector3,
	spin: float,
	swing: float,
	seed: int,
	boundary_radius: float = 33.0
) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var seeded_deviation: float = rng.randf_range(-0.012, 0.012)
	var position: Vector3 = release_position
	var velocity: Vector3 = release_velocity
	var samples: Array[Vector3] = [position]
	var elapsed: float = 0.0
	var bounced: bool = false
	var rolling: bool = false
	var boundary_reached: bool = false
	var boundary_type: String = ""
	var final_speed: float = velocity.length()

	for _step in range(MAX_STEPS):
		var lateral_acceleration: float = seeded_deviation
		if not bounced:
			lateral_acceleration += swing * 0.42
		else:
			lateral_acceleration += spin * 0.72
		velocity.x += lateral_acceleration * FIXED_STEP
		if not rolling:
			velocity.y -= GRAVITY * FIXED_STEP
		else:
			velocity.y = 0.0
			var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
			if horizontal_speed > 0.0:
				var friction_factor: float = maxf(0.0, 1.0 - 0.9 * FIXED_STEP)
				velocity.x *= friction_factor
				velocity.z *= friction_factor

		var previous_position: Vector3 = position
		position += velocity * FIXED_STEP
		elapsed += FIXED_STEP

		if not bounced and position.y <= BALL_RADIUS and velocity.y < 0.0:
			var crossing_height: float = previous_position.y - position.y
			var crossing_fraction: float = 1.0
			if crossing_height > 0.0:
				crossing_fraction = clampf((previous_position.y - BALL_RADIUS) / crossing_height, 0.0, 1.0)
			position = previous_position.lerp(position, crossing_fraction)
			position.y = BALL_RADIUS
			velocity.y = absf(velocity.y) * 0.34
			velocity.x *= 0.78
			velocity.z *= 0.78
			bounced = true
		elif bounced and position.y <= BALL_RADIUS and velocity.y < 0.0:
			position.y = BALL_RADIUS
			velocity.y = 0.0
			rolling = true

		samples.append(position)
		final_speed = velocity.length()
		var ground_distance: float = Vector2(position.x, position.z).length()
		if ground_distance >= boundary_radius:
			boundary_reached = true
			boundary_type = "FOUR" if bounced else "SIX"
			break
		if rolling and Vector2(velocity.x, velocity.z).length() < 0.12:
			break
		if elapsed >= float(MAX_STEPS) * FIXED_STEP:
			break

	return {
		"samples": samples,
		"duration": elapsed,
		"bounced": bounced,
		"rolling": rolling,
		"boundary": boundary_reached,
		"boundary_type": boundary_type,
		"final_position": position,
		"final_speed": final_speed,
	}

static func simulate_batted_ball(
	contact_position: Vector3,
	initial_velocity: Vector3,
	seed: int,
	boundary_radius: float = 68.0
) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var wind: float = rng.randf_range(-0.018, 0.018)
	var position: Vector3 = contact_position
	var velocity: Vector3 = initial_velocity
	var samples: Array[Vector3] = [position]
	var peak_height: float = position.y
	var bounced: bool = false
	var boundary: bool = false
	var boundary_type: String = ""
	var distance: float = 0.0
	for _step in range(360):
		velocity.x += wind * FIXED_STEP
		velocity.y -= GRAVITY * FIXED_STEP
		position += velocity * FIXED_STEP
		if position.y <= BALL_RADIUS and velocity.y < 0.0:
			position.y = BALL_RADIUS
			if not bounced:
				velocity.y = absf(velocity.y) * 0.22
				velocity.x *= 0.68
				velocity.z *= 0.68
				bounced = true
			else:
				velocity.y = 0.0
		if bounced and position.y <= BALL_RADIUS:
			var friction: float = maxf(0.0, 1.0 - 1.1 * FIXED_STEP)
			velocity.x *= friction
			velocity.z *= friction
		peak_height = maxf(peak_height, position.y)
		samples.append(position)
		distance = Vector2(position.x, position.z).length()
		if distance >= boundary_radius:
			boundary = true
			boundary_type = "FOUR" if bounced else "SIX"
			break
		if bounced and Vector2(velocity.x, velocity.z).length() < 0.12:
			break
	var catchable: bool = not boundary and not bounced and peak_height >= 3.2 and distance >= 16.0
	return {
		"samples": samples,
		"distance": distance,
		"peak_height": peak_height,
		"bounced": bounced,
		"boundary": boundary,
		"boundary_type": boundary_type,
		"catchable": catchable,
		"final_position": position,
	}
