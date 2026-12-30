extends GdUnitTestSuite
## ShotRecordingFormat: a recorded shot is read back as it was written, through real JSON; a text
## that is no recording is refused, and one too long to be read again is known before it is written.
## RULE-08, SAVE-01, SAVE-03.

const WITHIN: Vector3 = Vector3.ONE * 0.001

var _format := ShotRecordingFormat.new()


func test_a_recording_is_read_as_it_was_written() -> void:
	var shot := ShotRecording.new()
	shot.add_point(0.0, Vector3(0.1, 0.8, -0.3))
	shot.add_point(0.05, Vector3(0.123, 0.8, -0.3))
	shot.bumps = [ShotBump.new(0.05, Vector3(0.123, 0.8, -0.3), Vector3.LEFT)]
	shot.flights = [ShotFlight.new(0.4, 0.3, Vector3(0.6, 0.5, 0.3))]

	var text: String = JSON.stringify(_format.values_of(shot))
	var read: ShotRecording = _format.recording_of(JSON.parse_string(text)).value

	assert_int(read.points.size()).is_equal(2)
	assert_vector(read.points[1]).is_equal_approx(shot.points[1], WITHIN)
	assert_float(read.times[1]).is_equal_approx(0.05, 0.001)
	assert_vector(read.bumps[0].normal).is_equal_approx(Vector3.LEFT, WITHIN)
	assert_vector(read.bumps[0].place).is_equal_approx(shot.bumps[0].place, WITHIN)
	assert_float(read.flights[0].duration).is_equal_approx(0.3, 0.001)
	assert_vector(read.flights[0].landing).is_equal_approx(shot.flights[0].landing, WITHIN)


func test_what_is_no_recording_is_refused_with_a_reason(
	text: String,
	_test_parameters := [
		["3"],
		['{ "score": 3 }'],
		['{ "points": 3 }'],
		['{ "points": [[0, 0, 0]] }'],
		['{ "points": [[0, 0, 0, "0"]] }'],
		['{ "points": [[0, 0, 0, 1e999]] }'],
		['{ "bumps": [[0, 0, 0, 0]] }'],
		['{ "flights": [3] }'],
	]
) -> void:
	var parsed: Parsed = _format.recording_of(JSON.parse_string(text))

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()


func test_a_recording_too_long_to_be_read_again_is_known() -> void:
	var shot := ShotRecording.new()
	for index: int in ShotRecordingFormat.MAX_POINTS:
		shot.add_point(index, Vector3.ZERO)
	assert_bool(_format.can_hold(shot)).is_true()

	shot.add_point(ShotRecordingFormat.MAX_POINTS, Vector3.ZERO)

	assert_bool(_format.can_hold(shot)).is_false()
