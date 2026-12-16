extends Control

const NEXT_SCENE: String = "res://scenes/field/myroom.tscn"
const ENDING_SCENE: String = "res://scenes/field/ending.tscn"
const LOADING_SCENE: String = "res://scenes/system/Loading.tscn"

# Special Icons.png: third row (y = 32), first three 16 x 16 cells.
const STAR_SHEET: Texture2D = preload("res://image/Sprout Lands - UI Pack - Basic pack/Sprite sheets/Icons/special icons/Special Icons.png")
const STAR_REGION_SIZE: int = 16
const STAR_ROW_Y: int = 32
const STAR_DISPLAY_SIZE: int = 48
const SCORE_FIELDS: Array = [
	["Accuracy", "accuracy_score"],
	["Fluency", "fluency_score"],
	["Completeness", "completeness_score"],
	["Pronunciation", "pron_score"]
]

var evaluation_results: Array = []
var is_transitioning: bool = false

@onready var results_list: VBoxContainer = (
	$MarginContainer/AspectRatioContainer/ResultPanel/VBoxContainer/ScrollContainer/ResultsList
)

@onready var confirm_button: Button = (
	$MarginContainer/AspectRatioContainer/ResultPanel/VBoxContainer/ConfirmButton
)

@onready var scroll_container: ScrollContainer = (
	$MarginContainer/AspectRatioContainer/ResultPanel/VBoxContainer/ScrollContainer
)


func _ready() -> void:
	print("")
	print("========== [Score] 결과 씬 진입 ==========")

	# 결과 목록이 스크롤 영역의 가로 폭을 채우도록 합니다.
	results_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	results_list.add_theme_constant_override("separation", 16)

	# 스크롤 영역이 남는 세로 공간을 사용하도록 합니다.
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# 같은 함수가 연결되어 있다면 중복 연결하지 않습니다.
	if not confirm_button.pressed.is_connected(
		_on_confirm_button_pressed
	):
		confirm_button.pressed.connect(
			_on_confirm_button_pressed
		)

	# Loading.gd에서 저장한 평가 결과를 가져옵니다.
	set_results(Record.evaluation_results)


func set_results(new_results: Array) -> void:
	evaluation_results = new_results.duplicate(true)

	print(
		"[Score] 평가 결과 개수: ",
		evaluation_results.size()
	)
	print(
		"[Score] 평가 결과 데이터: ",
		JSON.stringify(evaluation_results)
	)

	if is_node_ready():
		_show_results()


func _show_results() -> void:
	_clear_results_list()
	confirm_button.text = "OK"
	confirm_button.disabled = is_transitioning

	if DialogueManager.dialogue_completed:
		var pending: int = DialogueManager.get_pending_records().size()
		_add_text("이번 대화 발음 평가: %d / %d개 완료" % [evaluation_results.size(), DialogueManager.expected_records], 22)
		if pending > 0:
			_add_text("평가에 실패한 %d개 파일이 남았습니다. 다시 시도하세요." % pending, 20)
			confirm_button.text = "실패한 녹음 다시 분석"
		elif DialogueManager.evaluation_complete():
			confirm_button.text = "엔딩 보기"
		else:
			confirm_button.text = "평가 결과 누락"
			confirm_button.disabled = true

	if evaluation_results.is_empty():
		_add_text(
			"발음 평가 결과가 없습니다.\n"
			+ "서버 연결 상태와 Loading 씬의 로그를 확인해주세요.",
			20
		)
		return

	_add_text(
		"총 %d개의 평가 결과" % evaluation_results.size(),
		22
	)

	for index in range(evaluation_results.size()):
		var entry_value: Variant = evaluation_results[index]

		if not (entry_value is Dictionary):
			_add_text(
				"%d. 결과 데이터 형식이 올바르지 않습니다."
				% [index + 1],
				18
			)
			continue

		var entry: Dictionary = entry_value
		var file_name: String = str(
			entry.get("file", "알 수 없는 파일")
		)

		var score_value: Variant = entry.get("result", null)
		var reference_text: String = str(entry.get("reference_text", ""))

		# Keep each recorded sentence and its four score rows together.
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _card_style())
		results_list.add_child(card)

		var item := VBoxContainer.new()
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_constant_override("separation", 6)
		card.add_child(item)

		_add_text_to(item, "%d. %s" % [index + 1, file_name], 18)
		if not reference_text.is_empty():
			_add_text_to(item, reference_text, 24)

		if score_value is Dictionary:
			var score: Dictionary = score_value
			for field in SCORE_FIELDS:
				_add_score_row(item, field[0], score.get(field[1], null))
		else:
			_add_text_to(item, "점수 데이터를 찾을 수 없습니다.", 20)

	scroll_container.scroll_vertical = 0

	print("[Score] 결과 목록 표시 완료")


func _clear_results_list() -> void:
	# 씬에 미리 넣어둔 예시 항목이나 이전 결과를 제거합니다.
	for child in results_list.get_children():
		results_list.remove_child(child)
		child.queue_free()


func _add_text(
	value: String,
	font_size: int = 18
) -> void:
	_add_text_to(results_list, value, font_size)


func _add_text_to(
	parent: Node,
	value: String,
	font_size: int = 18
) -> void:
	var label := Label.new()

	label.text = value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# 파일명이 길어도 가로로 넘치지 않도록 줄바꿈합니다.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	label.add_theme_font_size_override(
		"font_size",
		font_size
	)

	parent.add_child(label)


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e8cfa6")
	style.border_color = Color("#c49a6c")
	style.set_border_width_all(2)
	style.set_content_margin_all(14.0)
	return style


func _add_score_row(parent: Node, score_name: String, value: Variant) -> void:
	var row := HBoxContainer.new()
	row.name = score_name + "Row"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var title := Label.new()
	title.name = "ScoreName"
	title.text = score_name
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	row.add_child(title)

	var stars := HBoxContainer.new()
	stars.name = "Stars"
	stars.add_theme_constant_override("separation", 2)
	row.add_child(stars)

	var half_units: int = score_to_half_stars(value)
	for i in range(5):
		var star := TextureRect.new()
		# 0 = full, 1 = half, 2 = empty in the source third row.
		var cell: int = 2
		if half_units >= (i + 1) * 2:
			cell = 0
		elif half_units == i * 2 + 1:
			cell = 1
		var atlas := AtlasTexture.new()
		atlas.atlas = STAR_SHEET
		atlas.region = Rect2(cell * STAR_REGION_SIZE, STAR_ROW_Y, STAR_REGION_SIZE, STAR_REGION_SIZE)
		atlas.filter_clip = true
		star.texture = atlas
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.custom_minimum_size = Vector2(STAR_DISPLAY_SIZE, STAR_DISPLAY_SIZE)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if half_units < 0:
			# Missing/invalid data is not a real score of zero.
			star.modulate.a = 0.4
		stars.add_child(star)

	var number := Label.new()
	number.name = "ScoreValue"
	number.text = _format_score(value)
	number.custom_minimum_size.x = 104.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 28)
	row.add_child(number)


# 0..10 half-star units. Round to the nearest ten points, with 5 rounding up.
# -1 is missing/invalid data; display the five empty stars dimmed.
static func score_to_half_stars(value: Variant) -> int:
	if not _is_numeric_score(value):
		return -1
	return roundi(clampf(float(value), 0.0, 100.0) / 10.0)


static func _is_numeric_score(value: Variant) -> bool:
	if value is int or value is float:
		return is_finite(float(value))
	if value is String and value.is_valid_float():
		return is_finite(float(value))
	return false


func _format_score(value: Variant) -> String:
	if not _is_numeric_score(value):
		return "-"
	# Only the stars are rounded to tens. Keep the existing one-decimal numeric display.
	return "%.1f" % float(value)


func _on_confirm_button_pressed() -> void:
	if is_transitioning:
		return

	is_transitioning = true
	confirm_button.disabled = true

	var target_scene: String = NEXT_SCENE
	if DialogueManager.dialogue_completed:
		if not DialogueManager.get_pending_records().is_empty():
			target_scene = LOADING_SCENE
		elif DialogueManager.evaluation_complete():
			target_scene = ENDING_SCENE
		else:
			is_transitioning = false
			confirm_button.disabled = true
			return

	var err := get_tree().change_scene_to_file(target_scene)

	if err != OK:
		is_transitioning = false
		confirm_button.disabled = false

		push_error(
			"[Score] 다음 씬 전환 실패: %s / 오류: %s"
			% [target_scene, err]
		)


# 기존 pressed 시그널이 이 이름으로 연결되어 있어도 동작합니다.
func _on_next_button_pressed() -> void:
	_on_confirm_button_pressed()

