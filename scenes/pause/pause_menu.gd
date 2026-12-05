extends CanvasLayer

var _previous_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _previous_focus: Control
var _is_open: bool = false

@onready var _backdrop: ColorRect = $Backdrop
@onready var _pause_panel: Control = $PausePanel
@onready var _options_panel: Control = $OptionsPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backdrop.hide()
	_pause_panel.hide()
	_options_panel.hide()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if _options_panel.visible:
		_on_options_back_requested()
	elif _is_open:
		_resume_game()
	else:
		_open_pause_menu()

	get_viewport().set_input_as_handled()


func _open_pause_menu() -> void:
	_previous_mouse_mode = Input.get_mouse_mode()
	_previous_focus = get_viewport().gui_get_focus_owner()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	_is_open = true
	_backdrop.show()
	_pause_panel.show()


func _resume_game() -> void:
	get_tree().paused = false
	_is_open = false
	_options_panel.hide()
	_pause_panel.hide()
	_backdrop.hide()
	Input.set_mouse_mode(_previous_mouse_mode)

	if is_instance_valid(_previous_focus):
		_previous_focus.grab_focus()


func _on_resume_button_pressed() -> void:
	_resume_game()


func _on_options_button_pressed() -> void:
	_pause_panel.hide()
	_options_panel.show()


func _on_options_back_requested() -> void:
	_options_panel.hide()
	_pause_panel.show()


func _on_main_menu_button_pressed() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var error: Error = get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	if error != OK:
		push_error("Não foi possível voltar ao menu principal. Código de erro: %s" % error)
		_resume_game()
