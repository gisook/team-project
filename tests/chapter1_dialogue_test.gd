extends SceneTree
## godot --headless --path . --script res://tests/chapter1_dialogue_test.gd
## Simulates the UI completion signal; no microphone or server required.
const Catalog = preload("res://scenes/system/dialogue_catalog.gd")
const PlayerScene = preload("res://scenes/character/maincharacter/maincharacter.tscn")
const NpcScene = preload("res://scenes/character/npc/npc1.tscn")
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var manager = root.get_node("DialogueManager")
	var dialog = root.get_node("DialogUi")
	var record = root.get_node("Record")
	var player_actor = PlayerScene.instantiate()
	var npc_actor = NpcScene.instantiate()
	root.add_child(player_actor)
	root.add_child(npc_actor)
	# Exercise all three valid paths without saving real audio.
	for path in [0, 1, 2]:
		_check(manager.start_dialogue("enter", npc_actor), "start enter")
		_check(manager.npc_portrait != null and manager.player_portrait != null, "build both busts from front-facing frames")
		_check(dialog.portrait_rect.texture == manager.npc_portrait, "NPC message uses actual NPC portrait")
		_check(not manager.start_dialogue("enter"), "reject duplicate start")
		_advance(dialog)
		_check(record.target_text_label.text == Catalog.get_dialogue("enter")["record_text"], "first reference text")
		_check(record.portrait_rect.texture == manager.player_portrait, "recording prompt uses player portrait")
		_fake_record(record)
		_check(manager.current_dialogue_id == "dinner_find", "dinner find")
		_advance(dialog)
		_fake_record(record)
		_check(manager.current_dialogue_id == "sold_out", "sold out")
		_check(dialog.portrait_rect.texture == manager.npc_portrait, "branch choices use NPC portrait")
		_check(dialog.vbox_container.get_child(0).get_node("Label").text == "Recommend a product", "English branch choice")
		_check(dialog.vbox_container.get_child(1).get_node("Label").text == "Ask about the customer's preferences", "English preference choice")
		_choose(dialog, 0 if path < 2 else 1)
		_check(manager.record_count == 2, "branch choice does not record")
		if path < 2:
			_check(manager.current_dialogue_id == "suggestion_menu", "recommend branch")
			_check(dialog.portrait_rect.texture == manager.player_portrait, "player recommendation uses player portrait")
			_choose(dialog, path)
		else:
			_check(manager.current_dialogue_id == "customer_preferences", "preference branch")
		_check(record.current_locale == "en-US", "English assessment locale")
		_fake_record(record)
		var ending: String = "ending1" if path < 2 else "ending2"
		_check(manager.current_dialogue_id == ending, "ending branch")
		_check(dialog.portrait_rect.texture == manager.npc_portrait, "ending NPC portrait")
		_advance(dialog)
		_check(dialog.text_label.text.begins_with("Player:"), "final player message")
		_check(dialog.portrait_rect.texture == manager.player_portrait, "final player portrait")
		_advance(dialog)
		_check(manager.dialogue_completed and manager.ending_id == ending, "ending completion")
		_check(manager.expected_records == 3, "three recorded utterances")
		_check(not manager.get_ending_text().is_empty(), "ending text")
		# Reset simulated session only (the actual game quits after ending).
		manager.active = false
		manager.dialogue_completed = false
		manager.phase = 0
	_check(record.session_records.is_empty(), "no actual WAV files queued in test")
	print("Chapter 1 flow failures: ", failures)
	quit(0 if failures == 0 else 1)

func _advance(dialog) -> void:
	dialog.dialog_box.hide()
	dialog.message_closed.emit()

func _choose(dialog, index: int) -> void:
	dialog._on_chapter_choice_clicked(index)

func _fake_record(record) -> void:
	record.panel.hide()
	record.record_finished.emit()
