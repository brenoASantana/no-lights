extends Control


func _on_options_panel_back_requested() -> void:
	var error: Error = get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	if error != OK:
		push_error("Não foi possível voltar ao menu principal. Código de erro: %s" % error)
