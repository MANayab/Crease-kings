extends Node3D
class_name MatchSession

@onready var bowling: BowlingController = $BowlingController
@onready var batting: BattingController = $BattingController
@onready var hud: MatchHUD = $HUDLayer/MatchHUD
@onready var stadium_view: StadiumView = $Stadium3D
@onready var ball_visual: MeshInstance3D = $Stadium3D/BallVisual
@onready var ball_shadow: MeshInstance3D = $Stadium3D/BallShadow
@onready var ball_trail: Node3D = $Stadium3D/BallTrail
@onready var target_marker: MeshInstance3D = $Stadium3D/TargetMarker

var manager := MatchManager.new()
var computer := AIOpponent.new()
var match_seed: int = 44117
var animation_token: int = 0
var current_delivery_seed: int = 0
var active_samples: Array[Vector3] = []
var sample_cursor: int = 0
var sample_stride: int = 1
var sample_accumulator: float = 0.0
var hold_ball_at_end: bool = false
var previous_ball_height: float = 0.0

const BATTER_CONTACT_Z: float = 10.5
const PLAYER_SWING_TIMEOUT_SECONDS: float = 6.0

func _ready() -> void:
	var selected_difficulty: int = 1
	if get_tree().root.has_meta("ai_difficulty"):
		selected_difficulty = int(get_tree().root.get_meta("ai_difficulty"))
		get_tree().root.remove_meta("ai_difficulty")
	match clampi(selected_difficulty, 0, 2):
		0:
			computer.set_difficulty(OpponentController.Difficulty.EASY)
		1:
			computer.set_difficulty(OpponentController.Difficulty.MEDIUM)
		2:
			computer.set_difficulty(OpponentController.Difficulty.HARD)
	computer.set_seed(match_seed)
	hud.bowl_requested.connect(_on_bowl_requested)
	hud.replay_requested.connect(_on_replay_requested)
	batting.shot_resolved.connect(_on_shot_resolved)
	batting.timing_feedback.connect(hud.show_timing_feedback)
	bowling.target_changed.connect(_on_bowling_target_changed)
	bowling.target_confirmed.connect(_on_aim_confirmed)
	_on_bowling_target_changed(bowling.pitch_target)
	manager.start_match()
	AudioDirector.start_ambience()
	ball_visual.visible = false
	ball_shadow.visible = false
	_set_trail_visible(false)
	hud.update_match_state(manager)
	await _begin_next_delivery()

func _begin_next_delivery() -> void:
	if manager.state == MatchManager.MatchState.MATCH_END:
		hud.set_bowling_mode(false)
		hud.update_match_state(manager)
		hud.show_result(manager.result_text)
		return
	if manager.state == MatchManager.MatchState.INNINGS_BREAK:
		hud.set_bowling_mode(false)
		hud.show_timing_feedback("INNINGS BREAK • TARGET %d" % manager.target)
		await get_tree().create_timer(1.4).timeout
		manager.start_chase()
		hud.update_match_state(manager)
		await _begin_next_delivery()
		return
	if manager.innings_index == 0:
		bowling.touch_targeting_enabled = true
		hud.set_bowling_mode(true)
		stadium_view.set_bowling_view()
		hud.set_instruction("TAP THE PITCH TO AIM • PRESS BOWL")
		return
	bowling.touch_targeting_enabled = false
	hud.set_bowling_mode(false)
	stadium_view.set_batting_view()
	hud.set_instruction("COMPUTER BOWLING • SWIPE OR TAP TO BAT")
	var plan: Dictionary = computer.choose_bowling_plan()
	var delivery: BowlingController.DeliveryType = _delivery_type_from_name(str(plan.delivery_type))
	bowling.set_ai_delivery(plan.target, delivery, float(plan.pace))
	await _launch_delivery()

func _on_bowl_requested() -> void:
	if manager.state == MatchManager.MatchState.BOWLING and manager.innings_index == 0:
		bowling.set_delivery(hud.get_selected_delivery_type(), hud.get_selected_pace())
		await _launch_delivery()

func _launch_delivery() -> void:
	if not manager.begin_batting() or not manager.release_ball():
		return
	current_delivery_seed = match_seed + manager.innings_index * 1000 + manager.get_legal_balls() + manager.get_current_score()
	var parameters: Dictionary = bowling.get_delivery_parameters(current_delivery_seed)
	var flight: Dictionary = BallPhysics.simulate(
		parameters.release_position,
		parameters.release_velocity,
		float(parameters.spin),
		float(parameters.swing),
		current_delivery_seed
	)
	var samples: Array[Vector3] = flight.samples
	_play_trajectory(samples)
	var is_wide: bool = absf(bowling.pitch_target.x) > 0.96
	var is_no_ball: bool = float(parameters.pace) > 30.7
	if is_wide or is_no_ball:
		manager.resolve_ball(0, false, is_wide, is_no_ball)
		await get_tree().create_timer(1.0).timeout
		manager.continue_after_result()
		hud.update_match_state(manager)
		await _begin_next_delivery()
		return

	var contact_index: int = _find_batter_contact_index(samples)
	var contact_delay_ms: float = float(contact_index) * BallPhysics.FIXED_STEP * 1000.0
	batting.begin_delivery(samples, contact_delay_ms)
	var delivery_to_batter: Array[Vector3] = samples.slice(0, contact_index + 1)
	if manager.innings_index == 0:
		_play_trajectory(delivery_to_batter)
		var plan: Dictionary = computer.choose_batting_plan(
			batting.expected_contact_time_ms,
			bowling.pitch_target.x,
			bowling.pitch_target.y
		)
		var shot: BattingController.ShotType = _shot_type_from_name(str(plan.shot_type))
		batting.resolve_shot(float(plan.action_time_ms), shot, plan.direction, current_delivery_seed)
	else:
		_play_trajectory(delivery_to_batter, true)
		hud.set_instruction("BALL AT THE BATTER • SWIPE OR TAP TO HIT")
		await get_tree().create_timer(PLAYER_SWING_TIMEOUT_SECONDS).timeout
		if batting.delivery_active:
			# A missed input is a defensive dead-ball resolution, never an instant
			# dismissal caused by a fabricated late attacking shot.
			batting.resolve_shot(float(Time.get_ticks_msec()), BattingController.ShotType.DEFEND, Vector2(0.0, 1.0), current_delivery_seed)

func _on_shot_resolved(outcome: Dictionary) -> void:
	AudioDirector.play_bat_hit()
	if bool(outcome.wicket):
		AudioDirector.play_wicket()
		AudioDirector.play_stumps_hit()
	elif bool(outcome.boundary):
		AudioDirector.play_boundary_cheer()
	manager.resolve_ball(int(outcome.runs), bool(outcome.wicket))
	hud.update_match_state(manager)
	var batted_physics: Dictionary = outcome.physics
	var batted_samples: Array[Vector3] = batted_physics.samples
	set_meta("follow_ball_camera", true)
	_play_trajectory(batted_samples)
	await _finish_ball_and_continue()

func _finish_ball_and_continue() -> void:
	await get_tree().create_timer(1.6).timeout
	ball_visual.visible = false
	manager.continue_after_result()
	hud.update_match_state(manager)
	await _begin_next_delivery()

func _process(delta: float) -> void:
	if active_samples.is_empty():
		return
	sample_accumulator += delta
	while sample_accumulator >= 1.0 / 60.0 and sample_cursor < active_samples.size():
		sample_accumulator -= 1.0 / 60.0
		ball_visual.position = active_samples[sample_cursor]
		if previous_ball_height > 0.24 and ball_visual.position.y <= 0.24:
			AudioDirector.play_ball_bounce()
		previous_ball_height = ball_visual.position.y
		ball_shadow.position = Vector3(ball_visual.position.x, 0.035, ball_visual.position.z)
		ball_shadow.visible = true
		_update_ball_trail()
		if bool(get_meta("follow_ball_camera", false)):
			stadium_view.follow_ball(ball_visual.global_position, delta)
		sample_cursor += sample_stride
	if sample_cursor >= active_samples.size():
		active_samples.clear()
		if hold_ball_at_end:
			ball_visual.visible = true
			ball_shadow.visible = true
			_set_trail_visible(false)
		else:
			ball_visual.visible = false
			ball_shadow.visible = false
			_set_trail_visible(false)
			if bool(get_meta("follow_ball_camera", false)):
				remove_meta("follow_ball_camera")
				stadium_view.return_to_base_view(manager.innings_index == 1)

func _find_batter_contact_index(samples: Array[Vector3]) -> int:
	var best_index: int = 0
	var best_distance: float = INF
	for index: int in range(samples.size()):
		var distance: float = absf(samples[index].z - BATTER_CONTACT_Z)
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index

func _play_trajectory(samples: Array[Vector3], hold_at_end: bool = false) -> void:
	animation_token += 1
	active_samples = samples
	hold_ball_at_end = false
	sample_cursor = 0
	sample_accumulator = 0.0
	sample_stride = maxi(1, int(ceil(float(samples.size()) / 90.0)))
	hold_ball_at_end = hold_at_end
	ball_visual.visible = not samples.is_empty()
	ball_shadow.visible = not samples.is_empty()
	_set_trail_visible(not samples.is_empty())

func _update_ball_trail() -> void:
	var trail_nodes: Array[Node] = ball_trail.get_children()
	for index in range(trail_nodes.size()):
		var sample_index: int = maxi(0, sample_cursor - (index + 1) * 3)
		var trail_node := trail_nodes[index] as MeshInstance3D
		trail_node.visible = sample_cursor > (index + 1) * 2 and not active_samples.is_empty()
		if trail_node.visible:
			trail_node.position = active_samples[sample_index]

func _set_trail_visible(enabled: bool) -> void:
	for child in ball_trail.get_children():
		(child as MeshInstance3D).visible = enabled

func _on_bowling_target_changed(target: Vector2) -> void:
	var target_position := Vector3(target.x * 4.5, 0.14, lerpf(-12.0, 12.0, target.y))
	target_marker.position = target_position
	stadium_view.set_aim_target(Vector3(target_position.x, 0.0, target_position.z))

func _on_aim_confirmed(_target: Vector2) -> void:
	hud.show_timing_feedback("AIM SET")

func _delivery_type_from_name(value: String) -> BowlingController.DeliveryType:
	match value:
		"SPIN":
			return BowlingController.DeliveryType.SPIN
		"SWING":
			return BowlingController.DeliveryType.SWING
	return BowlingController.DeliveryType.PACE

func _shot_type_from_name(value: String) -> BattingController.ShotType:
	match value:
		"DEFEND":
			return BattingController.ShotType.DEFEND
		"LOFT":
			return BattingController.ShotType.LOFT
		"CUT":
			return BattingController.ShotType.CUT
	return BattingController.ShotType.DRIVE

func _on_replay_requested() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
