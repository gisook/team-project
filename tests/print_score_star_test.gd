extends SceneTree
## Run: godot --headless --path . --script res://tests/print_score_star_test.gd
## Uses fake result data only; does not record or contact the evaluation server.

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	# Load after project autoloads are initialized.
	var score_script = load("res://scenes/field/print_score.gd")
	var score_scene = load("res://scenes/field/print_score.tscn")
	var cases: Array = [[0, 0], [4.9, 0], [5, 1], [10, 1], [20, 2],
		[74.9, 7], [75, 8], [85, 9], [95, 10], [100, 10], [-10, 0],
		[120, 10], ["75.5", 8], [null, -1], ["bad", -1], [INF, -1], [NAN, -1]]
	for pair in cases:
		_check(score_script.score_to_half_stars(pair[0]) == pair[1], "rounding %s" % str(pair))
	root.size = Vector2i(1094, 730)
	var scene = score_scene.instantiate()
	root.add_child(scene)
	var fixture: Array = [{
		"file": "speech_example.wav",
		"reference_text": "Welcome! What are you looking for?",
		"result": {"accuracy_score": 75, "fluency_score": 50, "completeness_score": 100, "pron_score": 0}
	}]
	scene.set_results(fixture)
	await process_frame
	await process_frame
	var accuracy: Node = scene.find_child("AccuracyRow", true, false)
	var fluency: Node = scene.find_child("FluencyRow", true, false)
	var completeness: Node = scene.find_child("CompletenessRow", true, false)
	var pronunciation: Node = scene.find_child("PronunciationRow", true, false)
	_check(accuracy != null and fluency != null and completeness != null and pronunciation != null, "all four score rows present")
	if accuracy != null and fluency != null and completeness != null and pronunciation != null:
		_check_row(accuracy, [0, 0, 0, 0, 2], "75.0")
		_check_row(fluency, [0, 0, 1, 2, 2], "50.0")
		_check_row(completeness, [0, 0, 0, 0, 0], "100.0")
		_check_row(pronunciation, [2, 2, 2, 2, 2], "0.0")
		_check(accuracy.get_global_rect().end.x <= scene.scroll_container.get_global_rect().end.x + 1.0, "row fits scroll width")
		scene.set_results([{"file": "missing.wav", "result": {}}])
		await process_frame
		var missing: Node = scene.find_child("AccuracyRow", true, false)
		if missing != null:
			_check_row(missing, [2, 2, 2, 2, 2], "-")
			_check(missing.get_node("Stars").get_child(0).modulate.a < 1.0, "missing score dimmed")
		else:
			_check(false, "missing score has a row")
	scene.set_results([])
	await process_frame
	_check(scene.find_child("AccuracyRow", true, false) == null, "empty result clears rows")
	scene.queue_free()
	await process_frame
	print("Print score star test failures: ", failures)
	quit(0 if failures == 0 else 1)

func _check_row(row: Node, expected_cells: Array, expected_score: String) -> void:
	var stars: Node = row.get_node("Stars")
	_check(stars.get_child_count() == 5, "%s: five star icons" % row.name)
	for i in range(mini(5, stars.get_child_count())):
		var texture: AtlasTexture = stars.get_child(i).texture
		_check(texture.region == Rect2(expected_cells[i] * 16, 32, 16, 16), "%s: correct third-row star at %d" % [row.name, i])
	_check(row.get_node("ScoreValue").text == expected_score, "%s: original number" % row.name)
