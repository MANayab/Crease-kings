extends Control

@onready var difficulty_selector: OptionButton = $SafeMargin/MenuContent/DifficultySelector
@onready var play_button: Button = $SafeMargin/MenuContent/PlayButton
@onready var online_button: Button = $SafeMargin/MenuContent/OnlineRow/OnlineButton

func _ready() -> void:
	difficulty_selector.clear()
	difficulty_selector.add_item("Easy")
	difficulty_selector.add_item("Medium")
	difficulty_selector.add_item("Hard")
	difficulty_selector.select(1)
	online_button.disabled = true
	play_button.grab_focus()

func _on_play_pressed() -> void:
	get_tree().root.set_meta("ai_difficulty", difficulty_selector.selected)
	get_tree().change_scene_to_file("res://scenes/match.tscn")
