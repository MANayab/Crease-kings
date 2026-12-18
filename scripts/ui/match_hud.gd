extends Control
class_name MatchHUD

signal play_again_requested
signal main_menu_requested
signal bowl_requested

@onready var safe_frame: Control = $SafeFrame
@onready var score_label: Label = $SafeFrame/TopBar/ScorePanel/ScoreValue
@onready var overs_label: Label = $SafeFrame/TopBar/OversPanel/OversValue
@onready var target_label: Label = $SafeFrame/TopBar/FormatPanel/TargetValue
@onready var timing_label: Label = $SafeFrame/TimingFeedback
@onready var result_overlay: ColorRect = $SafeFrame/ResultOverlay
@onready var result_label: Label = $SafeFrame/ResultOverlay/ResultCard/ResultContent/ResultText
@onready var bowl_button: Button = $SafeFrame/BottomBar/Controls/BowlButton
@onready var instruction_label: Label = $SafeFrame/Instruction
@onready var delivery_selector: OptionButton = $SafeFrame/BottomBar/Controls/DeliverySelector
@onready var pace_slider: HSlider = $SafeFrame/BottomBar/Controls/PaceSlider
@onready var pace_value: Label = $SafeFrame/BottomBar/Controls/PaceValue
@onready var debug_toggle: CheckButton = $SafeFrame/BottomBar/Controls/DebugGroup/DebugToggle
@onready var fps_value: Label = $SafeFrame/BottomBar/Controls/DebugGroup/FPSValue

var feedback_tween: Tween
@onready var tracker: HBoxContainer = $SafeFrame/BallTracker
@onready var summary_label: Label = $SafeFrame/ResultOverlay/ResultCard/ResultContent/MatchSummary
var tracker_over_index: int = -1
var tracker_marks: Array[String] = []
var tracker_signature: String = ""

func _ready() -> void:
	_apply_safe_area()
	result_overlay.visible = false
	timing_label.text = ""
	timing_label.modulate.a = 0.0
	delivery_selector.clear()
	delivery_selector.add_item("PACE")
	delivery_selector.add_item("SPIN")
	delivery_selector.add_item("SWING")
	delivery_selector.select(0)
	pace_slider.value = 27.0
	_update_pace_value(27.0)
	debug_toggle.button_pressed = false
	fps_value.visible = false

func _process(_delta: float) -> void:
	if debug_toggle.button_pressed:
		fps_value.text = "FPS %d" % Engine.get_frames_per_second()

func _apply_safe_area() -> void:
	if not OS.has_feature("android"):
		return
	_apply_safe_area_rect(DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area())

func _apply_safe_area_rect(screen_size: Vector2i, safe_area: Rect2i) -> void:
	if screen_size.x <= 0 or screen_size.y <= 0 or safe_area.size.x <= 0 or safe_area.size.y <= 0:
		return
	var inset: float = 0.012
	safe_frame.anchor_left = clampf(float(safe_area.position.x) / float(screen_size.x) + inset, 0.0, 0.12)
	safe_frame.anchor_top = clampf(float(safe_area.position.y) / float(screen_size.y) + inset, 0.0, 0.12)
	safe_frame.anchor_right = clampf(float(safe_area.position.x + safe_area.size.x) / float(screen_size.x) - inset, 0.88, 1.0)
	safe_frame.anchor_bottom = clampf(float(safe_area.position.y + safe_area.size.y) / float(screen_size.y) - inset, 0.88, 1.0)

func update_match_state(manager: MatchManager) -> void:
	score_label.text = "%d / %d" % [manager.get_current_score(), manager.get_current_wickets()]
	overs_label.text = "%s / 3 OVERS" % manager.get_overs_text()
	if manager.innings_index == 1:
		target_label.text = "TARGET %d  •  RR %.1f" % [manager.target, manager.get_required_rate()]
	else:
		target_label.text = "3 OVERS  •  %d WKTS" % manager.config.wicket_limit
	_update_ball_tracker(manager)
	if manager.state == MatchManager.MatchState.MATCH_END:
		show_result(manager.result_text)

func show_timing_feedback(message: String) -> void:
	if feedback_tween != null and feedback_tween.is_running():
		feedback_tween.kill()
	timing_label.text = message.to_upper()
	timing_label.modulate.a = 1.0
	timing_label.show()
	feedback_tween = create_tween()
	feedback_tween.tween_interval(0.8)
	feedback_tween.tween_property(timing_label, "modulate:a", 0.0, 0.55)
	feedback_tween.tween_callback(_hide_timing_feedback)

func _hide_timing_feedback() -> void:
	timing_label.hide()

func show_result(message: String) -> void:
	result_label.text = message
	summary_label.text = ""
	result_overlay.visible = true

func show_result_summary(manager: MatchManager, boundaries: Array[int]) -> void:
	result_label.text = manager.result_text
	var first_rr: float = _run_rate(manager.innings_scores[0], manager.innings_legal_balls[0])
	var second_rr: float = _run_rate(manager.innings_scores[1], manager.innings_legal_balls[1])
	summary_label.text = "TEAM 1 %d/%d • %s ov • %d boundaries • RR %.2f\nTEAM 2 %d/%d • %s ov • %d boundaries • RR %.2f" % [
		manager.innings_scores[0], manager.innings_wickets[0], _overs(manager.innings_legal_balls[0]), boundaries[0], first_rr,
		manager.innings_scores[1], manager.innings_wickets[1], _overs(manager.innings_legal_balls[1]), boundaries[1], second_rr
	]
	result_overlay.visible = true

func _run_rate(runs: int, legal_balls: int) -> float:
	return float(runs) * 6.0 / float(legal_balls) if legal_balls > 0 else 0.0

func _overs(legal_balls: int) -> String:
	return "%d.%d" % [legal_balls / 6, legal_balls % 6]

func _update_ball_tracker(manager: MatchManager) -> void:
	var balls_for_over: int = manager.get_legal_balls()
	if manager.state == MatchManager.MatchState.BALL_RESULT and bool(manager.last_delivery.get("legal", true)) and balls_for_over > 0:
		balls_for_over -= 1
	var over_index: int = balls_for_over / 6
	if over_index != tracker_over_index:
		tracker_over_index = over_index
		tracker_marks.clear()
		tracker_signature = ""
	if manager.state != MatchManager.MatchState.BALL_RESULT:
		return
	var signature: String = "%d:%d:%d:%d" % [manager.get_current_score(), manager.get_current_wickets(), int(manager.last_delivery.get("total_runs", 0)), int(manager.last_delivery.get("legal", true))]
	if signature == tracker_signature:
		return
	tracker_signature = signature
	var mark: String = str(manager.last_delivery.get("total_runs", 0))
	if bool(manager.last_delivery.get("wicket", false)):
		mark = "W"
	elif bool(manager.last_delivery.get("wide", false)):
		mark = "Wd"
	elif bool(manager.last_delivery.get("no_ball", false)):
		mark = "Nb"
	tracker_marks.append(mark)
	while tracker_marks.size() > 6:
		tracker_marks.pop_front()
	for index in range(6):
		var cell: Label = tracker.get_child(index) as Label
		cell.text = tracker_marks[index] if index < tracker_marks.size() else "·"

func hide_result() -> void:
	result_overlay.visible = false

func _on_replay_pressed() -> void:
	play_again_requested.emit()

func _on_main_menu_pressed() -> void:
	main_menu_requested.emit()

func set_bowling_mode(enabled: bool) -> void:
	bowl_button.visible = enabled
	delivery_selector.visible = enabled
	pace_slider.visible = enabled
	pace_value.visible = enabled

func set_instruction(message: String) -> void:
	instruction_label.text = message

func _on_bowl_button_pressed() -> void:
	bowl_requested.emit()

func get_selected_delivery_type() -> BowlingController.DeliveryType:
	match delivery_selector.selected:
		1:
			return BowlingController.DeliveryType.SPIN
		2:
			return BowlingController.DeliveryType.SWING
	return BowlingController.DeliveryType.PACE

func get_selected_pace() -> float:
	return float(pace_slider.value)

func _on_pace_changed(value: float) -> void:
	_update_pace_value(value)

func _update_pace_value(value: float) -> void:
	pace_value.text = "%.1f m/s" % value

func _on_debug_toggled(enabled: bool) -> void:
	fps_value.visible = enabled
	if enabled:
		fps_value.text = "FPS %d" % Engine.get_frames_per_second()
