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
	if not camera.current or camera.near <= 0.0 or camera.far < 100.0:
		_fail("Gameplay camera must be current with a valid clipping range")
		return
	if camera.is_position_behind(pitch.global_position):
		_fail("Pitch must be in front of gameplay camera")
		return
	var camera_forward: Vector3 = -camera.global_transform.basis.z.normalized()
	var direction_to_pitch: Vector3 = (pitch.global_position - camera.global_position).normalized()
	if camera_forward.dot(direction_to_pitch) <= 0.99:
		_fail("Gameplay camera must point toward the pitch")
		return
	if not pitch.visible or pitch.mesh == null:
		_fail("Pitch mesh must be visible and assigned")
		return
	if environment_node.environment == null or sun.light_energy <= 0.0:
		_fail("Stadium environment and lighting must be assigned")
		return
	if ball.mesh == null or (ball.mesh as SphereMesh).radius < 0.36:
		_fail("Ball must be at least three times the original radius")
		return
	if not (ball.material_override is StandardMaterial3D) or not (ball.material_override as StandardMaterial3D).emission_enabled:
		_fail("Ball must have an emissive material")
		return
	if ball_shadow.mesh == null or ball_trail.get_child_count() < 3:
		_fail("Ball needs a ground shadow and three-part trail")
		return
	for player: Node3D in [bowler, batter, keeper, umpire]:
		if not (player.get_node_or_null("Body") is MeshInstance3D) or not (player.get_node_or_null("Head") is MeshInstance3D):
			_fail("%s needs visible body and head meshes" % player.name)
			return
	if batter.get_node_or_null("Bat") == null or bowler.get_node_or_null("ActiveRing") == null or batter.get_node_or_null("ActiveRing") == null:
		_fail("Batter bat and active player highlights must exist")
		return
	print("STADIUM_SCENE_TESTS_PASSED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
