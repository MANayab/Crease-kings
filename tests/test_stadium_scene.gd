extends SceneTree

const StadiumScene = preload("res://scenes/stadium_3d.tscn")

func _initialize() -> void:
	call_deferred("_run_stadium_checks")

func _run_stadium_checks() -> void:
	var stadium := StadiumScene.instantiate() as Node3D
	get_root().add_child(stadium)
	await process_frame

	var camera: Camera3D = stadium.get_node("GameplayCamera")
	var pitch: MeshInstance3D = stadium.get_node("Pitch")
	var environment_node: WorldEnvironment = stadium.get_node("WorldEnvironment")
	var sun: DirectionalLight3D = stadium.get_node("Sun")
	var ball: MeshInstance3D = stadium.get_node("BallVisual")
	var ball_shadow: MeshInstance3D = stadium.get_node("BallShadow")
	var ball_trail: Node3D = stadium.get_node("BallTrail")
	var bowler: Node3D = stadium.get_node("Bowler")
	var batter: Node3D = stadium.get_node("Batter")
	var keeper: Node3D = stadium.get_node("Wicketkeeper")
	var umpire: Node3D = stadium.get_node("Umpire")

	assert(camera.current, "Gameplay camera must be current")
	assert(camera.near > 0.0 and camera.far >= 100.0, "Gameplay camera clip range is invalid")
	assert(not camera.is_position_behind(pitch.global_position), "Pitch must be in front of gameplay camera")
	var camera_forward: Vector3 = -camera.global_transform.basis.z.normalized()
	var direction_to_pitch: Vector3 = (pitch.global_position - camera.global_position).normalized()
	assert(camera_forward.dot(direction_to_pitch) > 0.99, "Gameplay camera must point toward the pitch")
	assert(pitch.visible and pitch.mesh != null, "Pitch mesh must be visible and assigned")
	assert(environment_node.environment != null, "WorldEnvironment must be assigned")
	assert(sun.light_energy > 0.0, "Directional stadium light must illuminate the scene")
	assert(ball.mesh != null, "Ball visual mesh must be assigned")
	assert((ball.mesh as SphereMesh).radius >= 0.36, "Ball must be at least three times the original radius")
	assert(ball.material_override is StandardMaterial3D and (ball.material_override as StandardMaterial3D).emission_enabled, "Ball must have an emissive material")
	assert(ball_shadow.mesh != null and ball_trail.get_child_count() >= 3, "Ball needs a ground shadow and a short trail")
	for player: Node3D in [bowler, batter, keeper, umpire]:
		assert(player.get_node_or_null("Body") is MeshInstance3D, "%s needs a visible body" % player.name)
		assert(player.get_node_or_null("Head") is MeshInstance3D, "%s needs a visible head" % player.name)
	assert(batter.get_node_or_null("Bat") is MeshInstance3D, "Batter needs a visible bat")

	print("STADIUM_SCENE_TESTS_PASSED")
	quit(0)
