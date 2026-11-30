extends RefCounted

# 편의점 데모 대화 내용만 별도 파일로 분리합니다.
const FIRST_LINE: String = "안녕하세요"
const RECORD_LINE: String = "어서 오세요. 무엇을 찾으세요?"
const LAST_LINE: String = "저녁으로 간단하게 먹을 걸 찾고 있어요."

static func run(dialog_ui) -> void:
	# choice_on = false: 선택지 없이 Enter를 누르면 녹음으로 이동합니다.
	dialog_ui.show_dialogue(FIRST_LINE, false, RECORD_LINE)
	await dialog_ui.record_message_finished

	# 녹음 종료 입력이 마지막 대화를 바로 닫지 않도록 다음 프레임에 표시합니다.
	await dialog_ui.get_tree().process_frame
	dialog_ui.show_message(LAST_LINE)
	await dialog_ui.message_closed
