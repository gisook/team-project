extends Control

@onready var title_label: Label = $Center/VBox/Title
@onready var message_label: Label = $Center/VBox/Message
@onready var quit_button: Button = $Center/VBox/QuitButton

func _ready() -> void:
	var ending_text: String = DialogueManager.get_ending_text()
	if ending_text.is_empty() or not DialogueManager.evaluation_complete():
		title_label.text = "ENDING"
		message_label.text = "완료된 챕터 정보가 없습니다."
	else:
		title_label.text = "ENDING 01" if DialogueManager.ending_id == "ending1" else "ENDING 02"
		message_label.text = ending_text
	quit_button.pressed.connect(_on_quit_pressed)
	quit_button.grab_focus()

func _on_quit_pressed() -> void:
	quit_button.disabled = true
	get_tree().quit()
