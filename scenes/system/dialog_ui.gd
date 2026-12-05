extends CanvasLayer

signal choice_selected(choice_text: String)
signal message_closed
signal chapter_choice_selected(index: int)

@onready var dialog_box = $DialogBox
@onready var text_label = $DialogBox/TextureRect/TextLabel
@onready var portrait_rect: TextureRect = $DialogBox/TextureRect/Portrait
@onready var vbox_container = $DialogBox/VBoxContainer

var choice_button_scene = preload("res://scenes/system/choice_button.tscn")
var chapter_mode: bool = false
var chapter_has_choices: bool = false

func _ready() -> void:
	dialog_box.hide()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_font_size_override("font_size", 22)
	# Keep the existing texture but allow longer English sentences to wrap.
	vbox_container.add_theme_constant_override("separation", 10)

func show_message(text: String, portrait: Texture2D = null) -> void:
	chapter_mode = false
	_show_text(text, portrait)

func show_choices(text: String, choices: Array, portrait: Texture2D = null) -> void:
	chapter_mode = false
	_show_text(text, portrait)
	for choice_text in choices:
		var button = _make_choice_button(str(choice_text))
		button.pressed.connect(on_choice_clicked.bind(str(choice_text)))

func show_chapter_message(text: String, portrait: Texture2D = null) -> void:
	chapter_mode = true
	chapter_has_choices = false
	_show_text(text + "\n[Enter]", portrait)

func show_chapter_choices(text: String, choices: Array, portrait: Texture2D = null) -> void:
	chapter_mode = true
	chapter_has_choices = true
	_show_text(text, portrait)
	for index in range(choices.size()):
		var button = _make_choice_button(str(choices[index]))
		button.pressed.connect(_on_chapter_choice_clicked.bind(index))

func _show_text(text: String, portrait: Texture2D = null) -> void:
	clear_choices()
	portrait_rect.texture = portrait
	portrait_rect.visible = portrait != null
	text_label.text = text
	dialog_box.show()

func _make_choice_button(text: String) -> BaseButton:
	var button: BaseButton = choice_button_scene.instantiate()
	var label: Label = button.get_node("Label")
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(600, 75)
	vbox_container.add_child(button)
	return button

func clear_choices() -> void:
	for child in vbox_container.get_children():
		vbox_container.remove_child(child)
		child.queue_free()

func on_choice_clicked(choice_text: String) -> void:
	if not dialog_box.visible or chapter_mode:
		return
	dialog_box.hide()
	clear_choices()
	# Legacy Korean dialogue keeps its original assessment language.
	Record.show_record_ui(choice_text, "ko-KR")
	await Record.record_finished
	choice_selected.emit(choice_text)

func _on_chapter_choice_clicked(index: int) -> void:
	if not dialog_box.visible or not chapter_mode or not chapter_has_choices:
		return
	dialog_box.hide()
	clear_choices()
	chapter_choice_selected.emit(index)

func _input(event: InputEvent) -> void:
	if not dialog_box.visible:
		return
	if chapter_mode:
		if not chapter_has_choices and event.is_action_pressed("dialogue_advance") and not event.is_echo():
			dialog_box.hide()
			get_viewport().set_input_as_handled()
			message_closed.emit()
		elif event.is_action_pressed("interaction") or event.is_action_pressed("cancle"):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interaction") or event.is_action_pressed("cancle"):
		dialog_box.hide()
		clear_choices()
		get_viewport().set_input_as_handled()
		message_closed.emit()
