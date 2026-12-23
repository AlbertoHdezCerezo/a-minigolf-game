extends GdUnitTestSuite
## LevelEditorConsole: Enter passes the typed line on and clears it; the reply shows above.

var _console: LevelEditorConsole
var _lines: Array[String]


func before_test() -> void:
	_console = auto_free(LevelEditorConsole.new())
	add_child(_console)
	_lines = []
	_console.line_entered.connect(func(line: String) -> void: _lines.append(line))


func test_enter_passes_the_line_on_and_clears_it() -> void:
	var line: LineEdit = _console.get_node("Line")
	line.text = "fill 0 0 3 0"

	line.text_submitted.emit(line.text)
	line.text_submitted.emit("   ")

	assert_array(_lines).is_equal(["fill 0 0 3 0"])
	assert_str(line.text).is_empty()


func test_the_reply_shows_above_the_line() -> void:
	_console.show_reply("ok: saved")

	assert_str((_console.get_node("Reply") as Label).text).is_equal("ok: saved")
	assert_int(_console.get_node("Reply").get_index()).is_less(
		_console.get_node("Line").get_index()
	)


func test_it_is_put_away_until_it_is_asked_for() -> void:
	assert_bool(_console.visible).is_false()

	_console.toggle_console()
	assert_bool(_console.visible).is_true()

	_console.toggle_console()
	assert_bool(_console.visible).is_false()


func test_closing_it_puts_it_away() -> void:
	_console.toggle_console()

	_console.close_console()

	assert_bool(_console.visible).is_false()
