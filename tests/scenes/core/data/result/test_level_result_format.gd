extends GdUnitTestSuite
## LevelResultFormat: a result with its replay is read back the same, to the millimetre, from a text
## of under 1 KB; without a replay, or with one too long, it is written without; a wrong text is
## refused with a reason; and the texts of version 1 are still read. RULE-05, RULE-09, ARC-43.

## Four shots recorded on a hole, with bumps and a flight.
const FOUR_SHOTS: String = "res://tests/scenes/core/data/result/four_shots.json"
## The result of those shots as version 1 wrote it. Never write it again: later versions read it.
const VERSION_1: String = "res://tests/scenes/core/data/result/level_result_version_1.txt"
const USUAL_SIZE: int = 1024

var _format := LevelResultFormat.new()
var _replay_format := LevelReplayFormat.new(LevelReplay.MAX_SHOTS, LevelReplay.MAX_POINTS)


func test_a_result_is_read_as_it_was_written() -> void:
	var read: LevelResult = _format.parse(_format.to_text(_four_shots())).value

	_assert_is_the_four_shots(read)


func test_a_usual_level_takes_less_than_a_kilobyte() -> void:
	assert_int(_format.to_text(_four_shots()).length()).is_between(1, USUAL_SIZE - 1)


func test_a_text_of_version_1_is_still_read() -> void:
	var text: String = FileAccess.get_file_as_string(VERSION_1).strip_edges()

	var read: LevelResult = _format.parse(text).value

	_assert_is_the_four_shots(read)


func test_a_failed_level_with_no_replay_is_read_as_it_was_written() -> void:
	var read: LevelResult = _format.parse(_format.to_text(LevelResult.new(7, 90.5))).value

	assert_int(read.shots).is_equal(7)
	assert_float(read.seconds).is_equal_approx(90.5, 0.0001)
	assert_bool(read.is_completed).is_false()
	assert_int(read.score).is_zero()
	assert_object(read.replay).is_null()


func test_a_shot_with_no_points_keeps_its_bumps_and_flights() -> void:
	var shot := ShotRecording.new()
	shot.bumps = [ShotBump.new(0.1, Vector3(1.0, 2.0, -3.0), Vector3.LEFT)]
	shot.flights = [ShotFlight.new(0.2, 0.3, Vector3.ONE)]
	var result := _result_of([shot])

	var read: LevelResult = _format.parse(_format.to_text(result)).value

	assert_str(_replay_text(read.replay)).is_equal(_replay_text(result.replay))


func test_the_longest_replay_is_written() -> void:
	var shots: Array[ShotRecording] = []
	for index: int in LevelReplay.MAX_SHOTS:
		@warning_ignore("integer_division")  # Whole on purpose.
		shots.append(_shot(LevelReplay.MAX_POINTS / LevelReplay.MAX_SHOTS))

	var read: LevelResult = _format.parse(_format.to_text(_result_of(shots))).value

	assert_int(read.replay.shots.size()).is_equal(LevelReplay.MAX_SHOTS)


func test_a_result_is_written_without_a_replay_that_could_not_be_read(
	shots: int,
	points_each: int,
	place: Vector3,
	_test_parameters := [
		[LevelReplay.MAX_SHOTS + 1, 1, Vector3.ONE],
		[1, ShotRecordingFormat.MAX_POINTS + 1, Vector3.ONE],
		[3, 4000, Vector3.ONE],
		[1, 1, Vector3.RIGHT * ShotRecordingFormat.MAX_NUMBER * 2.0],
		[1, 1, Vector3.INF],
		[1, 1, Vector3(NAN, 0.0, 0.0)],
	]
) -> void:
	var played: Array[ShotRecording] = []
	for index: int in shots:
		played.append(_shot(points_each, place))

	var read: LevelResult = _format.parse(_format.to_text(_result_of(played))).value

	assert_int(read.score).is_equal(1160)
	assert_object(read.replay).is_null()


func test_what_is_no_result_gives_no_text() -> void:
	assert_str(_format.to_text(null)).is_empty()
	assert_str(_format.to_text(LevelReplay.new())).is_empty()
	assert_str(_format.to_text(LevelResult.new(-1))).is_empty()
	assert_str(_format.to_text(LevelResult.new(1, INF))).is_empty()


func test_a_result_cut_anywhere_is_refused_with_a_reason() -> void:
	var bytes: PackedByteArray = _bytes_of(_format.to_text(_four_shots()))

	for length: int in range(1, bytes.size()):
		var parsed: Parsed = _format.parse(_text_of(bytes.slice(0, length)))
		if parsed.value != null or parsed.error.is_empty():
			fail("Cut after %d bytes it was read." % length)
			return


## What is changed may still be a result, with another number in it: it is read or refused, never
## both and never neither.
func test_a_result_changed_anywhere_never_stops_the_game() -> void:
	var bytes: PackedByteArray = _bytes_of(_format.to_text(_four_shots()))
	var random := RandomNumberGenerator.new()
	random.seed = 304

	for index: int in bytes.size():
		var changed: PackedByteArray = bytes.duplicate()
		changed[index] = random.randi_range(0, 255)
		var parsed: Parsed = _format.parse(_text_of(changed))
		if (parsed.value == null) == parsed.error.is_empty():
			fail("With byte %d changed it was neither read nor refused." % index)
			return


func test_numbers_that_say_no_result_are_refused(
	numbers: Array,
	_test_parameters := [
		[[-1, 0, 1, 0, 0]],
		[[1, -1, 1, 0, 0]],
		[[1, 0, 2, 0, 0]],
		[[1, 0, 1, -1, 0]],
		[[1, 0, 1, 0, 2]],
		# A replay with an empty fingerprint: too many shots, then points, then bumps.
		[[1, 0, 1, 0, 1, 0, LevelReplay.MAX_SHOTS + 1]],
		[[1, 0, 1, 0, 1, 0, 1, ShotRecordingFormat.MAX_POINTS]],
		[[1, 0, 1, 0, 1, 0, 1, 0, ShotRecordingFormat.MAX_EVENTS + 1]],
		# A bump at a point that is not there.
		[[1, 0, 1, 0, 1, 0, 1, 0, 1, 5, 0, 0, 0, 0, 0, 0, 0, 0]],
	]
) -> void:
	var writer := ByteWriter.new()
	for number: int in numbers:
		writer.whole(number)

	var parsed: Parsed = _format.parse(_text_of(writer.bytes))

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()


func _four_shots() -> LevelResult:
	var result := LevelResult.new(4, 61.234, true, 1160)
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOUR_SHOTS))
	result.replay = _replay_format.replay_of(data).value
	return result


func _assert_is_the_four_shots(read: LevelResult) -> void:
	assert_int(read.shots).is_equal(4)
	assert_float(read.seconds).is_equal_approx(61.234, 0.0001)
	assert_bool(read.is_completed).is_true()
	assert_int(read.score).is_equal(1160)
	assert_str(_replay_text(read.replay)).is_equal(_replay_text(_four_shots().replay))


## Every number of [param replay], to the millimetre.
func _replay_text(replay: LevelReplay) -> String:
	return JSON.stringify(_replay_format.values_of(replay)).replace("-0.0,", "0.0,")


func _result_of(shots: Array[ShotRecording]) -> LevelResult:
	var result := LevelResult.new(shots.size(), 10.0, true, 1160)
	result.replay = LevelReplay.new("abc")
	result.replay.shots = shots
	return result


func _shot(points: int, place := Vector3.ONE) -> ShotRecording:
	var shot := ShotRecording.new()
	for index: int in points:
		shot.add_point(index * 0.05, place)
	return shot


func _bytes_of(text: String) -> PackedByteArray:
	var packed: PackedByteArray = Marshalls.base64_to_raw(text.get_slice(".", 1))
	return packed.decompress(PackedFormat.MAX_SIZE, FileAccess.COMPRESSION_DEFLATE)


func _text_of(bytes: PackedByteArray) -> String:
	return "1." + Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE))
