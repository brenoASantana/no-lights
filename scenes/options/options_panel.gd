extends Control

signal back_requested

@onready var volume_slider: HSlider = $CenterContainer/PanelContainer/VBoxContainer/VolumeRow/VolumeSlider


func _ready() -> void:
	var master_bus_index: int = AudioServer.get_bus_index("Master")
	if master_bus_index < 0:
		volume_slider.editable = false
		push_error("O barramento de áudio 'Master' não foi encontrado.")
		return

	if AudioServer.is_bus_mute(master_bus_index):
		volume_slider.value = 0.0
	else:
		volume_slider.value = clampf(db_to_linear(AudioServer.get_bus_volume_db(master_bus_index)), 0.0, 1.0)


func _on_volume_slider_value_changed(value: float) -> void:
	var master_bus_index: int = AudioServer.get_bus_index("Master")
	if master_bus_index < 0:
		push_error("O barramento de áudio 'Master' não foi encontrado.")
		return

	var is_muted: bool = is_zero_approx(value)
	AudioServer.set_bus_mute(master_bus_index, is_muted)
	if not is_muted:
		AudioServer.set_bus_volume_db(master_bus_index, linear_to_db(value))


func _on_back_button_pressed() -> void:
	back_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		back_requested.emit()
		get_viewport().set_input_as_handled()
