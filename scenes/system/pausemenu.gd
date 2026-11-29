extends CanvasLayer

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"

@onready var menu_panel: Control = $MenuPanel
@onready var resume_button: Node = $MenuPanel/TextureRect/Resume
@onready var quit_button: Node = $MenuPanel/TextureRect/Quit


func _ready() -> void:
	# 일시정지 중에도 이 메뉴는 입력을 받아야 합니다.
	process_mode = Node.PROCESS_MODE_ALWAYS
	menu_panel.visible = false

	resume_button.pressed.connect(_on_resume_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if _is_main_scene():
		return

	toggle_menu()
	get_viewport().set_input_as_handled()


func toggle_menu() -> void:
	if menu_panel.visible:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	menu_panel.visible = true
	get_tree().paused = true


func close_menu() -> void:
	menu_panel.visible = false
	get_tree().paused = false


func _on_resume_pressed() -> void:
	# 메뉴를 닫고 게임을 다시 진행합니다.
	close_menu()


func _on_quit_pressed() -> void:
	# 메인 메뉴로 이동하기 전에 일시정지를 해제해야 합니다.
	get_tree().paused = false
	menu_panel.visible = false

	var err: Error = get_tree().change_scene_to_file(MAIN_MENU_SCENE)

	if err != OK:
		push_error("메인 메뉴 전환 실패: %s / %s" % [MAIN_MENU_SCENE, error_string(err)])


func _is_main_scene() -> bool:
	var current := get_tree().current_scene
	return current != null and current.scene_file_path == MAIN_MENU_SCENE
