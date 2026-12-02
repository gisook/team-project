extends RefCounted

const DEFAULT_START_ID := "greeting"

const DIALOGUES := {
	"greeting": {
		"text": "저녁 식사 대용 제품 추천해주세요.",
		"choices": {
			"치킨도시락을 추천 드립니다.": "lunch",
			"이 돈까스 삼각김밥을 추천드립니다.": "rice_ball",
		},
	},
	"lunch": {
		"text": "이걸 추천해준 이유가 뭔가요?",
		"choices": {
			"여기 도시락 중에서 가장 맛있습니다.": "lunch_select",
		},
	},
	"rice_ball": {
		"text": "이걸 추천해준 이유가 뭔가요?",
		"choices": {
			"가격도 착하고 맛있고 든든합니다.": "rice_ball_select",
		},
	},
	"lunch_select": {
		"text": "8000d원? 좀 많이 비싸네요, 아까 그 삼각김밥 줘보세요",
		"next_id": "rice_ball_select",
	},
	"rice_ball_select": {
		"text": "1500원 치고는 많이 든든하네요, 이걸로 결제할게요",
		"choices": {
			"넵, 1500원 결제 도와드릴게요": "sell",
		},
	},
	"sell": {
		"text": "수고하세요",
		"choices": {"안녕히 계세요": ""},
	},
}

static func run(dialog_ui, start_id: String = DEFAULT_START_ID) -> void:
	await dialog_ui.play_sequence(DIALOGUES, start_id)
