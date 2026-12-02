extends CanvasLayer

signal choice_selected(choice_text: String)
signal message_closed
# 선택지 없는 녹음이 끝났을 때 사용하는 별도 신호입니다.
signal record_message_finished

@onready var dialog_box = $DialogBox
@onready var text_label = $DialogBox/TextLabel
@onready var vbox_container = $DialogBox/VBoxContainer

# 1. 분리해둔 버튼 씬 파일을 메모리에 미리 불러옵니다(preload).
# (괄호 안의 경로는 실제 choice_button.tscn을 저장한 경로로 정확히 맞춰주세요)
var choice_button_scene = preload("res://scenes/system/choice_button.tscn")

# 선택지 없이 Enter로 녹음창을 열기 위한 상태입니다.
var _record_on_enter: bool = false
var _record_text: String = ""
var _showing_choices: bool = false
var _recording: bool = false
var _sequence_running: bool = false

func _ready():
	dialog_box.visible = false

func show_message(text: String):
	_record_on_enter = false
	_record_text = ""
	_showing_choices = false
	text_label.text = text
	clear_choices()
	vbox_container.hide()
	dialog_box.visible = true

# 새 공통 호출 방식. choice_on이 false이면 선택지 배열을 전달하지 않아도 됩니다.
func show_dialogue(text: String, choice_on: bool = true, record_text: String = "", choices: Array = []):
	if choice_on:
		show_choices(text, choices)
	else:
		show_message(text)
		_record_text = record_text
		_record_on_enter = true

# 선택지와 녹음 문장이 없는 대사는 닫기 입력을 기다립니다.
func play_sequence(dialogues_by_id: Dictionary, start_id: String) -> void:
	if _sequence_running or _recording or dialog_box.visible:
		return
	_sequence_running = true
	var current_id := start_id

	while not current_id.is_empty():
		if not dialogues_by_id.has(current_id):
			push_warning("등록되지 않은 대화 ID: " + current_id)
			break

		var dialogue: Dictionary = dialogues_by_id[current_id]
		var text := String(dialogue["text"])
		var record_text := String(dialogue.get("record_text", ""))
		var branches: Dictionary = dialogue.get("choices", {})
		var next_id := String(dialogue.get("next_id", ""))

		if not branches.is_empty():
			show_choices(text, branches.keys())
			var selected_text: String = await choice_selected
			next_id = String(branches[selected_text])
		elif record_text.is_empty():
			show_message(text)
			await message_closed
		else:
			show_dialogue(text, false, record_text)
			await record_message_finished

		current_id = next_id
		if not current_id.is_empty():
			await get_tree().process_frame

	_sequence_running = false

func show_choices(text: String, choices: Array):
	_record_on_enter = false
	_record_text = ""
	_showing_choices = true
	text_label.text = text
	clear_choices()
	vbox_container.show()
	dialog_box.visible = true
	
	for choice_text in choices:
		# 2. 씬 파일(PackedScene)로부터 새로운 버튼 노드를 생성(instantiate)합니다.
		var new_btn = choice_button_scene.instantiate()
		new_btn.text = choice_text
		
		new_btn.pressed.connect(func(): on_choice_clicked(choice_text))
		vbox_container.add_child(new_btn)

func clear_choices():
	# 3. VBoxContainer 안에는 이제 우리가 코드로 추가한 버튼들만 존재하므로,
	# 예외 없이(if문 없이) 전부 지워주면 됩니다.
	for child in vbox_container.get_children():
		child.queue_free()

func on_choice_clicked(choice_text: String):
	if _recording or not dialog_box.visible:
		return
	_recording = true
	print("플레이어 선택: " + choice_text)
	
	# 1. 클릭하는 순간 기존 대화 상자를 화면에서 숨깁니다.
	dialog_box.visible = false
	
	# 2. Autoload에 등록된 RecordUi를 불러와서, 방금 누른 텍스트를 넘겨주고 창을 띄웁니다.
	Record.show_record_ui(choice_text)
	
	# 3. 플레이어가 녹음 창에서 녹음을 마치고 창이 닫힐 때(record_finished)까지 여기서 코드를 일시 정지하고 기다립니다.
	await Record.record_finished
	
	# 4. 녹음 및 파일 저장이 모두 무사히 끝났으므로, 원래 기다리고 있던 NPC 스크립트 쪽으로 신호를 보냅니다.
	_recording = false
	choice_selected.emit(choice_text)

# 선택지 없이 기존 Record UI를 그대로 호출합니다.
func _record_without_choice(record_text: String):
	Record.show_record_ui(record_text)
	await Record.record_finished
	_recording = false
	record_message_finished.emit()

func _input(event):
	if not dialog_box.visible or _recording:
		return

	# 기존 interaction 입력은 유지하고 일반 대화에는 Enter도 허용합니다.
	var advance: bool = event.is_action_pressed("interaction")
	if not _showing_choices and event is InputEventKey:
		advance = advance or (event.pressed and not event.echo and (
			event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER
		))
	if not advance:
		return

	# 같은 키 입력이 뒤쪽 NPC나 녹음 UI로 전달되지 않도록 먼저 소비합니다.
	get_viewport().set_input_as_handled()
	if _showing_choices:
		return
	dialog_box.visible = false

	if _record_on_enter:
		var record_text := _record_text
		_record_on_enter = false
		_record_text = ""
		_recording = true
		# 현재 입력 처리가 끝난 다음 녹음창을 엽니다.
		call_deferred("_record_without_choice", record_text)
	else:
		message_closed.emit()
