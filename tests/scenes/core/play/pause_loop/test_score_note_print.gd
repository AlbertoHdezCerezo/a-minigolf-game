extends GdUnitTestSuite
## ScoreNotePrint: a row for each result, with its score, its shots and its time, and none for a
## place nobody took. FLOW-09, SAVE-02.

const SCORE_NOTE_PRINT: PackedScene = preload(
	"res://scenes/core/play/pause_loop/score_note_print.tscn"
)


func test_it_writes_a_row_for_each_result() -> void:
	var note: ScoreNotePrint = auto_free(SCORE_NOTE_PRINT.instantiate())
	add_child(note)
	var best: Array[LevelResult] = [
		LevelResult.new(1, 14.0, true, 1620), LevelResult.new(3, 62.0, true)
	]
	note.show_results(best)

	var rows: Control = note.get_node(^"%Rows")
	assert_bool((rows.get_child(0) as Control).visible).is_true()
	assert_bool((rows.get_child(1) as Control).visible).is_true()
	assert_bool((rows.get_child(2) as Control).visible).is_false()
	assert_str((rows.get_child(0).get_node(^"Score") as Label).text).is_equal("1,620")
	assert_str((rows.get_child(1).get_node(^"Score") as Label).text).is_equal("-")
	assert_str((rows.get_child(0).get_node(^"Time") as Label).text).is_equal("0:14")
	assert_str((rows.get_child(1).get_node(^"Time") as Label).text).is_equal("1:02")
	assert_str((rows.get_child(1).get_node(^"Shots") as Label).text).contains("3")
