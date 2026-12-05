extends Node
## Shared state survives the map -> Loading -> score -> ending scene changes.
signal dialogue_finished(ending_id: String)

const Catalog = preload("res://scenes/system/dialogue_catalog.gd")
const Portrait = preload("res://scenes/system/dialogue_portrait.gd")
enum Phase { IDLE, NPC_MESSAGE, CHOICE, RECORDING, FINAL_NPC, FINAL_PLAYER, COMPLETE }

var phase: Phase = Phase.IDLE
var active: bool = false
var dialogue_completed: bool = false
var chapter_id: String = ""
var current_dialogue_id: String = ""
var ending_id: String = ""
var session_id: String = ""
var record_count: int = 0
var expected_records: int = 0
var _turn: Dictionary = {}
var _record_next_id: String = ""
var _evaluation_results: Array = []
var npc_portrait: Texture2D
var player_portrait: Texture2D

func _ready() -> void:
	DialogUi.message_closed.connect(_on_message_closed)
	DialogUi.chapter_choice_selected.connect(_on_choice_selected)
	Record.record_finished.connect(_on_record_finished)

func start_dialogue(start_id: String, npc_actor: Node = null) -> bool:
	if active or Record.is_recording or Record.panel.visible or DialogUi.dialog_box.visible:
		return false
	if Catalog.get_dialogue(start_id).is_empty():
		push_error("Unknown dialogue: " + start_id)
		return false
	npc_portrait = Portrait.from_actor(npc_actor)
	player_portrait = Portrait.from_player(get_tree())
	active = true
	dialogue_completed = false
	chapter_id = "chapter_1"
	ending_id = ""
	session_id = "%s_%s" % [str(Time.get_unix_time_from_system()), str(Time.get_ticks_usec())]
	record_count = 0
	expected_records = 0
	_evaluation_results.clear()
	Record.evaluation_results.clear()
	_show_turn(start_id)
	return true

func _show_turn(id: String) -> void:
	_turn = Catalog.get_dialogue(id)
	if _turn.is_empty():
		push_error("Missing dialogue: " + id)
		return
	current_dialogue_id = id
	var npc_text: String = str(_turn.get("npc_text", ""))
	if bool(_turn.get("choice_on", false)):
		var labels: Array[String] = []
		for choice in _turn.get("choices", []):
			labels.append(str(choice.get("label", "")))
		phase = Phase.CHOICE
		var prompt: String = "Choose a product to recommend."
		var speaker_portrait: Texture2D = player_portrait
		if not npc_text.is_empty():
			prompt = "Customer: " + npc_text
			speaker_portrait = npc_portrait
		DialogUi.show_chapter_choices(prompt, labels, speaker_portrait)
	elif _turn.has("ending_id"):
		phase = Phase.FINAL_NPC
		DialogUi.show_chapter_message("Customer: " + npc_text, npc_portrait)
	elif not npc_text.is_empty():
		phase = Phase.NPC_MESSAGE
		DialogUi.show_chapter_message("Customer: " + npc_text, npc_portrait)
	else:
		_begin_record(str(_turn.get("record_text", "")), str(_turn.get("next_id", "")))

func _on_message_closed() -> void:
	if not active:
		return
	match phase:
		Phase.NPC_MESSAGE:
			if bool(_turn.get("record_on", false)):
				_begin_record(str(_turn.get("record_text", "")), str(_turn.get("next_id", "")))
			else:
				_show_turn(str(_turn.get("next_id", "")))
		Phase.FINAL_NPC:
			phase = Phase.FINAL_PLAYER
			DialogUi.show_chapter_message("Player: " + str(_turn.get("player_text", "")), player_portrait)
		Phase.FINAL_PLAYER:
			_finish_dialogue()

func _on_choice_selected(index: int) -> void:
	if not active or phase != Phase.CHOICE:
		return
	var choices: Array = _turn.get("choices", [])
	if index < 0 or index >= choices.size():
		return
	var choice: Dictionary = choices[index]
	var next_id: String = str(choice.get("next_id", ""))
	if bool(_turn.get("record_on", false)):
		_begin_record(str(choice.get("record_text", "")), next_id)
	else:
		_show_turn(next_id)

func _begin_record(text: String, next_id: String) -> void:
	phase = Phase.RECORDING
	_record_next_id = next_id
	Record.show_record_ui(text, str(_turn.get("locale", "en-US")), session_id, record_count + 1, player_portrait)

func _on_record_finished() -> void:
	if not active or phase != Phase.RECORDING:
		return
	# Record emits only after WAV save and queue append succeed.
	record_count += 1
	_show_turn(_record_next_id)

func _finish_dialogue() -> void:
	if phase != Phase.FINAL_PLAYER:
		return
	ending_id = str(_turn.get("ending_id", ""))
	expected_records = record_count
	phase = Phase.COMPLETE
	dialogue_completed = true
	dialogue_finished.emit(ending_id)

func get_pending_records() -> Array:
	var pending: Array = []
	for entry in Record.session_records:
		if entry is Dictionary and str(entry.get("session_id", "")) == session_id:
			pending.append(entry)
	return pending

func merge_evaluation_results(new_results: Array) -> Array:
	# Successful results remain visible when only failed recordings are retried.
	for entry in new_results:
		if entry is Dictionary:
			var order: int = int(entry.get("record_order", 0))
			var found: bool = false
			for i in range(_evaluation_results.size()):
				if int(_evaluation_results[i].get("record_order", 0)) == order:
					_evaluation_results[i] = entry
					found = true
					break
			if not found:
				_evaluation_results.append(entry)
	_evaluation_results.sort_custom(func(a, b): return int(a.get("record_order", 0)) < int(b.get("record_order", 0)))
	return _evaluation_results.duplicate(true)

func evaluation_complete() -> bool:
	return dialogue_completed and expected_records > 0 and _evaluation_results.size() == expected_records and get_pending_records().is_empty()

func get_ending_text() -> String:
	return Catalog.get_ending(ending_id)

func _input(event: InputEvent) -> void:
	# Pause/menu transitions must not abandon the current session.
	if active and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
