extends Control

@onready var master_slider: HSlider = $SafeMargin/SettingsContent/MasterSlider
@onready var effects_slider: HSlider = $SafeMargin/SettingsContent/EffectsSlider
@onready var music_slider: HSlider = $SafeMargin/SettingsContent/MusicSlider
@onready var mute_toggle: CheckButton = $SafeMargin/SettingsContent/MuteToggle

func _ready() -> void:
	master_slider.value = AudioDirector.master_volume
	effects_slider.value = AudioDirector.effects_volume
	music_slider.value = AudioDirector.music_volume
	mute_toggle.button_pressed = AudioDirector.muted

func _on_master_changed(value: float) -> void:
	AudioDirector.set_master_volume(value)

func _on_effects_changed(value: float) -> void:
	AudioDirector.set_effects_volume(value)

func _on_music_changed(value: float) -> void:
	AudioDirector.set_music_volume(value)

func _on_mute_toggled(value: bool) -> void:
	AudioDirector.set_muted(value)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
