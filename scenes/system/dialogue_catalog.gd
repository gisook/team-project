extends RefCounted
## Chapter 1 data. Choice labels are not necessarily spoken reference text.
## Other dialogue systems under res://scripts remain independent.
const DIALOGUES: Dictionary = {
	"enter": {
		"npc_text": "Hello!",
		"choice_on": false, "record_on": true,
		"record_text": "Welcome! What are you looking for?",
		"next_id": "dinner_find", "locale": "en-US"
	},
	"dinner_find": {
		"npc_text": "Excuse me, where can I find the triangle kimbap?",
		"choice_on": false, "record_on": true,
		"record_text": "We're out of triangle kimbap, but we have sandwiches and lunch boxes.",
		"next_id": "sold_out", "locale": "en-US"
	},
	"sold_out": {
		"npc_text": "Both sound good. Which one should I choose?",
		"choice_on": true, "record_on": false,
		"choices": [
			{"label": "Recommend a product", "next_id": "suggestion_menu"},
			{"label": "Ask about the customer's preferences", "next_id": "customer_preferences"}
		]
	},
	"suggestion_menu": {
		"choice_on": true, "record_on": true, "locale": "en-US",
		"choices": [
			{"label": "I'd recommend a sandwich if you want something light.",
			"record_text": "I'd recommend a sandwich if you want something light.", "next_id": "ending1"},
			{"label": "I'd recommend a lunch box if you want something filling.",
			"record_text": "I'd recommend a lunch box if you want something filling.", "next_id": "ending1"}
		]
	},
	"customer_preferences": {
		"choice_on": false, "record_on": true, "locale": "en-US",
		"record_text": "Would you like something light or something filling?",
		"next_id": "ending2"
	},
	"ending1": {
		"npc_text": "I'll go with your recommendation. Thanks for helping me choose!",
		"choice_on": false, "record_on": false,
		"player_text": "Thank you. Enjoy your meal!",
		"ending_id": "ending1"
	},
	"ending2": {
		"npc_text": "I feel like having something filling today. I'll take a lunch box. Thanks for asking!",
		"choice_on": false, "record_on": false,
		"player_text": "Thank you. Enjoy your meal!",
		"ending_id": "ending2"
	}
}

const ENDINGS: Dictionary = {
	"ending1": "내 생각을 말해 손님의 선택을 도왔습니다. 오늘의 응대를 마쳤습니다.",
	"ending2": "먼저 질문해 손님이 원하는 것을 알아봤습니다. 오늘의 응대를 마쳤습니다."
}

static func get_dialogue(id: String) -> Dictionary:
	return DIALOGUES.get(id, {}).duplicate(true)

static func get_ending(id: String) -> String:
	return str(ENDINGS.get(id, ""))
