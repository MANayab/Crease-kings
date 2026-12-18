extends Control

@onready var difficulty_selector: OptionButton = $SafeMargin/MenuContent/DifficultySelector
@onready var play_button: Button = $SafeMargin/MenuContent/PlayButton
@onready var online_button: Button = $SafeMargin/MenuContent/OnlineRow/OnlineButton
@onready var settings_button: Button = $SafeMargin/MenuContent/SettingsButton
@onready var quit_button: Button = $SafeMargin/MenuContent/QuitButton

func _ready() -> void:
	difficulty_selector.clear()
	difficulty_selector.add_item("Easy")
	difficulty_selector.add_item("Medium")
	difficulty_selector.add_item("Hard")
	difficulty_selector.select(1)
	online_button.disabled = true
	play_button.grab_focus()
	AudioDirector.start_ambience()

func _on_play_pressed() -> void:
	get_tree().root.set_meta("ai_difficulty", difficulty_selector.selected)
	get_tree().change_scene_to_file("res://scenes/match.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings_screen.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
