extends GdUnitTestSuite
## LevelRecordFormat: a record is written and read back the same, a field left out has its usual
## value, and a text that breaks the format is refused with a reason. SAVE-02, SAVE-03.

const RECORD: String = '{ "version": 1, "best": [%s] }'
const RESULT: String = '{ "shots": 1, "seconds": 3 }'

var _format := LevelRecordFormat.new()


func test_a_record_is_read_as_it_was_written() -> void:
	var record := LevelRecord.new()
	record.is_unlocked = true
	record.add(LevelResult.new(2, 14.5, true, 1110))
	record.add(LevelResult.new(3, 9.25, true))

	var read: LevelRecord = _format.parse(_format.to_text(record)).value

	assert_bool(read.is_unlocked).is_true()
	assert_int(read.best.size()).is_equal(2)
	assert_int(read.best[0].score).is_equal(1110)
	assert_int(read.best[0].shots).is_equal(2)
	assert_float(read.best[0].seconds).is_equal_approx(14.5, 0.001)
	assert_bool(read.best[0].is_completed).is_true()
	assert_int(read.best[1].shots).is_equal(3)


func test_what_is_left_out_has_its_usual_value() -> void:
	var record: LevelRecord = _format.parse('{ "version": 1 }').value

	assert_bool(record.is_unlocked).is_false()
	assert_array(record.best).is_empty()


func test_a_result_from_before_there_were_scores_still_reads() -> void:
	var record: LevelRecord = _format.parse(RECORD % RESULT).value

	assert_int(record.best[0].score).is_zero()
	assert_int(record.best[0].shots).is_equal(1)


func test_a_text_that_breaks_the_format_is_refused_with_a_reason(
	text: String,
	_test_parameters := [
		['{ "version": 2 }'],
		['{ "version": 1, "score": 3 }'],
		['{ "version": 1, "unlocked": "yes" }'],
		['{ "version": 1, "best": 3 }'],
		[RECORD % "3"],
		[RECORD % '{ "shots": 2 }'],
		[RECORD % '{ "shots": -1, "seconds": 3 }'],
		[RECORD % '{ "shots": 1, "seconds": 3, "score": -1 }'],
		[RECORD % '{ "shots": 1, "seconds": 3, "score": "high" }'],
		[RECORD % '{ "shots": 1.5, "seconds": 3 }'],
		[RECORD % '{ "shots": 1, "seconds": -3 }'],
		[RECORD % '{ "shots": 1, "seconds": 1e999 }'],
		[RECORD % '{ "shots": 1, "seconds": 3, "style": 4 }'],
		[RECORD % ", ".join([RESULT, RESULT, RESULT, RESULT])],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()
