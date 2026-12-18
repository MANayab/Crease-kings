extends SceneTree

func _initialize() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	if not ResourceLoader.exists("res://assets/icon.svg"):
		_fail("Project icon resource is missing")
		return
	if not AudioDirector.has_method("play_bat_hit") or not AudioDirector.has_method("play_boundary_cheer"):
		_fail("Audio event API is incomplete")
		return
	var generated: AudioStreamWAV = AudioDirector._make_tone(0.08, 220.0, 0.5, 1)
	if generated.data.is_empty():
		_fail("Procedural audio generation returned an empty stream")
		return

	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	get_root().add_child(menu)
	await process_frame
	var online: Button = menu.get_node("SafeMargin/MenuContent/OnlineRow/OnlineButton")
	if not online.disabled:
		_fail("Play Online must remain disabled")
		return
	if menu.get_node_or_null("SafeMargin/MenuContent/SettingsButton") == null:
		_fail("Settings button missing from main menu")
		return
	if menu.get_node_or_null("SafeMargin/MenuContent/QuitButton") == null:
		_fail("Quit button missing from main menu")
		return

	var settings: Control = load("res://scenes/settings_screen.tscn").instantiate()
	get_root().add_child(settings)
	await process_frame
	if settings.get_node_or_null("SafeMargin/SettingsContent/MasterSlider") == null:
		_fail("Master volume control missing")
		return
	if settings.get_node_or_null("SafeMargin/SettingsContent/EffectsSlider") == null:
		_fail("Effects volume control missing")
		return
	if settings.get_node_or_null("SafeMargin/SettingsContent/MusicSlider") == null:
		_fail("Music volume control missing")
		return

	var stadium: Node3D = load("res://scenes/stadium_3d.tscn").instantiate()
	get_root().add_child(stadium)
	await process_frame
	var environment: WorldEnvironment = stadium.get_node("WorldEnvironment")
	if environment.environment.background_mode != Environment.BG_SKY:
		_fail("Stadium sky gradient is not configured")
		return
	if stadium.get_node("MowingStripes").get_child_count() < 10:
		_fail("Outfield mowing stripes are missing")
		return
	if stadium.get_node_or_null("NorthCrowd") == null or stadium.get_node_or_null("SouthCrowd") == null:
		_fail("Stadium crowd stands are missing")
		return
	if stadium.get_node_or_null("WestAdvertBoard") == null or stadium.get_node_or_null("EastAdvertBoard") == null:
		_fail("Boundary advert boards are missing")
		return

	var hud: Control = load("res://scenes/match_hud.tscn").instantiate()
	get_root().add_child(hud)
	await process_frame
	var manager = preload("res://scripts/game/match_manager.gd").new()
	manager.start_match()
	manager.innings_scores = [42, 38]
	manager.innings_wickets = [1, 2]
	manager.innings_legal_balls = [18, 15]
	manager.result_text = "Team 1 wins by 4 runs."
	hud.show_result_summary(manager, [3, 2])
	if not hud.get_node("SafeFrame/ResultOverlay").visible:
		_fail("Match summary overlay did not open")
		return
	if hud.get_node("SafeFrame/ResultOverlay/ResultCard/ResultContent/MatchSummary").text.is_empty():
		_fail("Match summary statistics are empty")
		return
	if hud.get_node_or_null("SafeFrame/BallTracker/Ball6") == null:
		_fail("Ball-by-ball tracker is missing")
		return
	if hud.get_node_or_null("SafeFrame/ResultOverlay/ResultCard/ResultContent/PlayAgainButton") == null:
		_fail("Play Again button missing")
		return
	if hud.get_node_or_null("SafeFrame/ResultOverlay/ResultCard/ResultContent/MainMenuButton") == null:
		_fail("Main Menu button missing")
		return

	print("PHASE2_PRESENTATION_TESTS_PASSED")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
