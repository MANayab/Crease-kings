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
	boundary_radius: float = 68.0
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

		position += velocity * FIXED_STEP
		elapsed += FIXED_STEP

		if not bounced and position.y <= BALL_RADIUS and velocity.y < 0.0:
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
