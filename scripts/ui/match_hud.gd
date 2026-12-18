extends Control
class_name MatchHUD

signal replay_requested
signal bowl_requested

@onready var score_label: Label = $SafeMargin/TopBar/ScorePanel/ScoreValue
@onready var overs_label: Label = $SafeMargin/TopBar/OversPanel/OversValue
@onready var target_label: Label = $SafeMargin/TopBar/TargetPanel/TargetValue
@onready var timing_label: Label = $TimingFeedback
@onready var result_overlay: ColorRect = $ResultOverlay
@onready var result_label: Label = $ResultOverlay/ResultCard/ResultContent/ResultText
@onready var bowl_button: Button = $BowlButton
@onready var instruction_label: Label = $Instruction

func _ready() -> void:
	result_overlay.visible = false
	timing_label.text = ""

func update_match_state(manager: MatchManager) -> void:
	score_label.text = "%d / %d" % [manager.get_current_score(), manager.get_current_wickets()]
	overs_label.text = "OVERS  %s / 3" % manager.get_overs_text()
	if manager.innings_index == 1:
		target_label.text = "TARGET  %d\nRR  %.1f" % [manager.target, manager.get_required_rate()]
	else:
		target_label.text = "3 OVERS  •  %d WICKETS" % manager.config.wicket_limit
	if manager.state == MatchManager.MatchState.MATCH_END:
		show_result(manager.result_text)

func show_timing_feedback(message: String) -> void:
	timing_label.text = message.to_upper()

func show_result(message: String) -> void:
	result_label.text = message
	result_overlay.visible = true

func hide_result() -> void:
	result_overlay.visible = false

func _on_replay_pressed() -> void:
	replay_requested.emit()

func set_bowling_mode(enabled: bool) -> void:
	bowl_button.visible = enabled

func set_instruction(message: String) -> void:
	instruction_label.text = message

func _on_bowl_button_pressed() -> void:
	bowl_requested.emit()
