extends SceneTree

const HudScene = preload("res://scenes/match_hud.tscn")

func _initialize() -> void:
	call_deferred("_run_layout_checks")

func _run_layout_checks() -> void:
	var root_window: Window = get_root()
	var hud: MatchHUD = HudScene.instantiate()
	root_window.add_child(hud)
	hud.set_bowling_mode(true)
	hud._on_debug_toggled(true)
	hud.show_timing_feedback("GOOD")

	var test_sizes: Array[Vector2i] = [
		Vector2i(1280, 720),
		Vector2i(1560, 720),
		Vector2i(1600, 720),
	]
	for test_size: Vector2i in test_sizes:
		root_window.size = test_size
		var inset := Vector2i(maxi(8, int(test_size.x * 0.025)), maxi(8, int(test_size.y * 0.015)))
		var safe_area := Rect2i(inset, test_size - inset * 2)
		hud._apply_safe_area_rect(test_size, safe_area)
		await process_frame
		await process_frame
		var viewport_rect := Rect2(Vector2.ZERO, hud.get_viewport_rect().size)
		if not _check(viewport_rect.size.x > 0.0 and viewport_rect.size.y > 0.0, "Viewport must have a valid size"):
			return
		var actual_aspect: float = viewport_rect.size.x / viewport_rect.size.y
		var expected_aspect: float = float(test_size.x) / float(test_size.y)
		if not _check(absf(actual_aspect - expected_aspect) < 0.02, "Viewport did not adopt requested aspect ratio at %dx%d" % [test_size.x, test_size.y]):
			return
		var safe_frame_rect: Rect2 = hud.safe_frame.get_global_rect()
		var expected_safe_rect := Rect2(Vector2(inset), Vector2(test_size - inset * 2))
		if not _check(
			safe_frame_rect.position.x >= expected_safe_rect.position.x - 1.0
			and safe_frame_rect.position.y >= expected_safe_rect.position.y - 1.0
			and safe_frame_rect.end.x <= expected_safe_rect.end.x + 1.0
			and safe_frame_rect.end.y <= expected_safe_rect.end.y + 1.0,
			"Safe frame must remain inside the display safe area at %dx%d" % [test_size.x, test_size.y]
		):
			return
		if not _check_control_tree(hud, viewport_rect, "%dx%d" % [test_size.x, test_size.y]):
			return
		print("HUD_LAYOUT_RATIO_PASSED %dx%d" % [test_size.x, test_size.y])

	print("HUD_LAYOUT_TESTS_PASSED")
	quit(0)

func _check(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
		return false
	return true

func _check_control_tree(parent: Node, viewport_rect: Rect2, aspect_label: String) -> bool:
	var visible_siblings: Array[Control] = []
	for child: Node in parent.get_children():
		if child is Control and (child as Control).visible:
			var control: Control = child as Control
			var control_rect: Rect2 = control.get_global_rect()
			if not _check(
				control_rect.position.x >= viewport_rect.position.x - 1.0
				and control_rect.position.y >= viewport_rect.position.y - 1.0
				and control_rect.end.x <= viewport_rect.end.x + 1.0
				and control_rect.end.y <= viewport_rect.end.y + 1.0,
				"%s leaves viewport at %s: %s" % [control.get_path(), aspect_label, control_rect]
			):
				return false
			visible_siblings.append(control)
			if not _check_control_tree(control, viewport_rect, aspect_label):
				return false

	for first_index: int in range(visible_siblings.size()):
		for second_index: int in range(first_index + 1, visible_siblings.size()):
			var first: Control = visible_siblings[first_index]
			var second: Control = visible_siblings[second_index]
			if not _check(
				not first.get_global_rect().intersects(second.get_global_rect()),
				"%s overlaps %s at %s" % [first.get_path(), second.get_path(), aspect_label]
			):
				return false
	return true
