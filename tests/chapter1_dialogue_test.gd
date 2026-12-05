extends SceneTree
## godot --headless --path . --script res://tests/chapter1_dialogue_test.gd
## Simulates the UI completion signal; no microphone or server required.
const Catalog = preload("res://scenes/system/dialogue_catalog.gd")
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
	# Exercise all three valid paths without saving real audio.
	for path in [0, 1, 2]:
		_check(manager.start_dialogue("enter"), "start enter")
		_check(not manager.start_dialogue("enter"), "reject duplicate start")
		_advance(dialog)
		_check(record.target_text_label.text == Catalog.get_dialogue("enter")["record_text"], "first reference text")
		_fake_record(record)
		_check(manager.current_dialogue_id == "dinner_find", "dinner find")
		_advance(dialog)
		_fake_record(record)
		_check(manager.current_dialogue_id == "sold_out", "sold out")
		_choose(dialog, 0 if path < 2 else 1)
		_check(manager.record_count == 2, "branch choice does not record")
		if path < 2:
			_check(manager.current_dialogue_id == "suggestion_menu", "recommend branch")
			_choose(dialog, path)
		else:
			_check(manager.current_dialogue_id == "customer_preferences", "preference branch")
		_check(record.current_locale == "en-US", "English assessment locale")
		_fake_record(record)
		var ending: String = "ending1" if path < 2 else "ending2"
		_check(manager.current_dialogue_id == ending, "ending branch")
		_advance(dialog)
		_check(dialog.text_label.text.begins_with("Player:"), "final player message")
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
