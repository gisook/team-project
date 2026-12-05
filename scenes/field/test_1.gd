extends Node2D

const LOADING_SCENE = "res://scenes/system/Loading.tscn"
const NEXT_SCENE = "res://scenes/field/myroom.tscn"

var is_transitioning: bool = false

func _ready() -> void:
	var npc = get_node_or_null("Npc1")
	if npc != null and not str(npc.dialogue_start_id).is_empty():
		# Chapter 1 ends automatically; the schedule button cannot skip it.
		$UI/Button.hide()
		DialogueManager.dialogue_finished.connect(_on_dialogue_finished)

func _on_dialogue_finished(_ending_id: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	call_deferred("_change_scene", LOADING_SCENE)

func _on_button_pressed() -> void:
	if is_transitioning or DialogueManager.active:
		return
	is_transitioning = true
	var target_scene: String = LOADING_SCENE
	if Record.session_records.is_empty():
		target_scene = NEXT_SCENE
	_change_scene(target_scene)

func _change_scene(target_scene: String) -> void:
	var err := get_tree().change_scene_to_file(target_scene)
	if err != OK:
		is_transitioning = false
		push_error("씬 전환 실패: %s / 오류: %s" % [target_scene, err])
