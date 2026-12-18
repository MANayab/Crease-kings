extends SceneTree

const Bowling = preload("res://scripts/controllers/bowling_controller.gd")
const StadiumScene = preload("res://scenes/stadium_3d.tscn")

func _initialize() -> void:
	call_deferred("_run_projection_checks")

func _run_projection_checks() -> void:
	var root_window: Window = get_root()
	var stadium: Node3D = StadiumScene.instantiate()
	root_window.add_child(stadium)
	await process_frame
	var camera: Camera3D = stadium.get_node("GameplayCamera")
	for viewport_size: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		root_window.size = viewport_size
		await process_frame
		await process_frame
		var samples: Array[Vector2] = [
			Vector2(viewport_size.x * 0.5, viewport_size.y * 0.52),
			Vector2(viewport_size.x * 0.42, viewport_size.y * 0.58),
			Vector2(viewport_size.x * 0.58, viewport_size.y * 0.58),
		]
		for touch: Vector2 in samples:
			var point: Vector3 = Bowling.project_touch_to_pitch(camera, touch)
			if not point.is_finite():
				_fail("Touch ray missed pitch at %s for %s" % [touch, viewport_size])
				return
			if point.x < -4.5 or point.x > 4.5 or point.z < -12.0 or point.z > 12.0:
				_fail("Projected aim escaped pitch bounds: %s" % point)
				return
		print("AIM_PROJECTION_RATIO_PASSED %dx%d" % [viewport_size.x, viewport_size.y])
	print("AIM_PROJECTION_TESTS_PASSED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
