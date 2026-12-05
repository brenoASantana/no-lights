extends RichTextLabel

var timer_per_letter: float = 0.03
var actual_tween: Tween
var soundtrack: AudioStream = preload("res://assets/audio/Library Studies - Pentagram Home Video/A Warning Before Reading.ogg")


func _ready() -> void:
	AudioGlobal.stop_music()
	AudioGlobal.play_music(soundtrack)

	var introduction: Array = System.pages["prologo"]
	var room_data: Dictionary = System.pages["comodos"][System.current_room]
	var opening_text: String = "\n".join(PackedStringArray(introduction))
	opening_text += "\n\n" + room_data["descricao"]
	opening_text += "\n\nDigite 'ajuda' para ver os comandos."

	_print_terminal(opening_text)
	$LineEdit.grab_focus()


func _print_terminal(new_phrase: String, final_event: Callable = Callable()) -> void:
	if actual_tween:
		actual_tween.kill()

	var initial_character_count: int = get_total_character_count()
	append_text(new_phrase)
	visible_characters = initial_character_count

	var final_character_count: int = get_total_character_count()
	var new_character_count: int = final_character_count - initial_character_count
	var calculated_time: float = float(new_character_count) * timer_per_letter

	actual_tween = create_tween()
	actual_tween.tween_property(self, "visible_characters", final_character_count, calculated_time)

	if final_event.is_valid():
		actual_tween.tween_callback(final_event)


func _interpret_command(input: String) -> void:
	var words: PackedStringArray = input.split(" ", false)
	if words.is_empty():
		return

	var verb: String = words[0]
	var object: String = " ".join(words.slice(1))

	match verb:
		"ajuda", "help":
			_print_terminal(str(System.pages["ajuda"]))
		"olhar", "investigar":
			_process_action("olhar", object)
		"pegar", "coletar":
			_process_action("pegar", object)
		"ler":
			_process_action("ler", object)
		"ir":
			if words.size() == 2:
				_move_to_room(words[1])
			else:
				_print_terminal("Use: ir [comodo]. Exemplo: ir corredor.")
		"inventario":
			_print_inventory()
		"usar", "utilizar":
			if words.size() == 3:
				_process_interaction(words[1], words[2])
			else:
				_print_terminal("Use: usar [item] [alvo]. Exemplo: usar chave_quarto porta_quarto.")
		_:
			_print_terminal("Comando inválido. Digite 'ajuda' para ver os comandos.")


func _process_action(verb: String, object: String) -> void:
	var room_data: Dictionary = System.pages["comodos"][System.current_room]
	if object.is_empty():
		if verb == "olhar":
			_print_terminal(room_data["descricao"])
		else:
			_print_terminal("Especifique o que você quer " + verb + ".")
		return

	var category: String = ""
	match verb:
		"olhar":
			category = "olhar"
		"pegar":
			category = "itens"
		"ler":
			category = "documentos"

	var entries: Dictionary = room_data.get(category, {})
	if not entries.has(object):
		_print_terminal("Você não pode " + verb + " isso agora.")
		return

	if category == "itens":
		if System.inventory.has(object):
			_print_terminal("Você já pegou esse item. Ele está no seu inventário.")
			return
		System.inventory.append(object)

	var item_data: Variant = entries[object]
	if item_data is Dictionary:
		var event_callback: Callable = _event_sound_callback(item_data)
		_print_terminal(str(item_data["texto"]), event_callback)
	elif item_data is String:
		_print_terminal(item_data)
		if verb == "olhar" and object == "janela":
			System.change_sanity(-10)
	else:
		push_error("Formato de conteúdo inválido para '%s' no cômodo '%s'." % [object, System.current_room])


func _process_interaction(inventory_item: String, scenario_target: String) -> void:
	var room_data: Dictionary = System.pages["comodos"][System.current_room]
	var interactions: Dictionary = room_data.get("interacoes", {})
	if not interactions.has(scenario_target):
		_print_terminal("Não faz sentido usar isso aí.")
		return

	var interaction_data: Dictionary = interactions[scenario_target]
	var required_item: String = interaction_data["requer"]
	if inventory_item != required_item or not System.inventory.has(inventory_item):
		_print_terminal(interaction_data["texto_falha"])
		return

	var unlocked_door: String = interaction_data.get("desbloqueia", "")
	if not unlocked_door.is_empty() and not System.unlocked_doors.has(unlocked_door):
		System.unlocked_doors.append(unlocked_door)

	var final_event: Callable = _event_sound_callback(interaction_data)
	if interaction_data.get("destino", "") == "fase2":
		final_event = Callable(self, "_finish_phase_one").bind(final_event)

	_print_terminal(str(interaction_data["texto_sucesso"]), final_event)


func _move_to_room(destination: String) -> void:
	var room_data: Dictionary = System.pages["comodos"][System.current_room]
	var exits: Dictionary = room_data.get("saidas", {})
	if not exits.has(destination):
		_print_terminal("Você não encontra uma passagem para esse cômodo.")
		return

	var exit_data: Variant = exits[destination]
	var next_room: String = ""
	var door_id: String = ""
	if exit_data is Dictionary:
		next_room = exit_data.get("destino", "")
		door_id = exit_data.get("porta", "")
	elif exit_data is String:
		next_room = exit_data
	else:
		push_error("Saída inválida '%s' no cômodo '%s'." % [destination, System.current_room])
		return

	if not door_id.is_empty() and not System.unlocked_doors.has(door_id):
		_print_terminal("A porta está trancada. Procure a chave e use-a na porta.")
		return

	var rooms: Dictionary = System.pages["comodos"]
	if not rooms.has(next_room):
		push_error("O cômodo de destino '%s' não existe." % next_room)
		return

	System.current_room = next_room
	_print_terminal(str(rooms[next_room]["descricao"]))


func _print_inventory() -> void:
	if System.inventory.is_empty():
		_print_terminal("Seu inventário está vazio.")
		return

	_print_terminal("Inventário: " + ", ".join(PackedStringArray(System.inventory)))


func _event_sound_callback(event_data: Dictionary) -> Callable:
	if not event_data.has("event_sound"):
		return Callable()

	var event_sound: String = str(event_data["event_sound"])
	var audio_path: String = "res://assets/audio/" + event_sound + ".ogg"
	if not ResourceLoader.exists(audio_path):
		push_warning("Gatilho de som '%s' aguarda o arquivo: %s" % [event_sound, audio_path])
		return Callable()

	var audio_stream: AudioStream = load(audio_path) as AudioStream
	if audio_stream == null:
		push_error("O recurso não é um AudioStream: " + audio_path)
		return Callable()

	return AudioGlobal.play_sfx.bind(audio_stream)


func _finish_phase_one(event_callback: Callable) -> void:
	if event_callback.is_valid():
		event_callback.call()
	_start_phase_two()


func _start_phase_two() -> void:
	var error: Error = get_tree().change_scene_to_file("res://scenes/phase_2d/phase_2d.tscn")
	if error != OK:
		push_error("Não foi possível iniciar a fase 2D. Código de erro: %s" % error)


func _on_line_edit_gui_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_text_submit"):
		return

	$LineEdit.accept_event()
	var command_typed: String = $LineEdit.text
	$LineEdit.clear()
	var clean_answer: String = command_typed.to_lower().strip_edges()
	if clean_answer.is_empty():
		return

	text = "> " + command_typed + "\n\n"
	_interpret_command(clean_answer)
