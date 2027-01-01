extends GdUnitTestSuite
## LevelReplayFormat: a replay is read back as it was written, through real JSON; what is no replay,
## or one longer than it was told to take, is refused with a reason; a shot too long to be read
## again is left out. RULE-09, SAVE-01, SAVE-03.

const MAX_SHOTS: int = 3
const MAX_POINTS: int = 5

var _format := LevelReplayFormat.new(MAX_SHOTS, MAX_POINTS)


func test_a_replay_is_read_as_it_was_written() -> void:
	var replay := LevelReplay.new("abc")
	replay.shots = [_shot(2), _shot(1)]
	replay.shots[1].bumps = [ShotBump.new(0.0, Vector3.ZERO, Vector3.LEFT)]

	var text: String = JSON.stringify(_format.values_of(replay))
	var read: LevelReplay = _format.replay_of(JSON.parse_string(text)).value

	assert_str(read.hole_fingerprint).is_equal("abc")
	assert_int(read.shots.size()).is_equal(2)
	assert_int(read.shots[0].points.size()).is_equal(2)
	assert_int(read.shots[1].bumps.size()).is_equal(1)


func test_a_shot_too_long_to_be_read_again_is_left_out() -> void:
	var replay := LevelReplay.new("abc")
	replay.shots = [_shot(1), _shot(ShotRecordingFormat.MAX_POINTS + 1)]

	var shots: Array = _format.values_of(replay)["shots"]

	assert_int(shots.size()).is_equal(1)


func test_what_is_no_replay_is_refused_with_a_reason(
	text: String,
	_test_parameters := [
		["3"],
		["{}"],
		['{ "hole": 3 }'],
		['{ "hole": "abc", "score": 3 }'],
		['{ "hole": "abc", "shots": 3 }'],
		['{ "hole": "abc", "shots": [3] }'],
		['{ "hole": "abc", "shots": [{}, {}, {}, {}] }'],
		[
			(
				'{ "hole": "abc", "shots": [{ "points": [[0,0,0,0],[1,0,0,0],[2,0,0,0]] },'
				+ (' { "points": [[0,0,0,0],[1,0,0,0],[2,0,0,0]] }] }')
			)
		],
	]
) -> void:
	var parsed: Parsed = _format.replay_of(JSON.parse_string(text))

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()


func _shot(points: int) -> ShotRecording:
	var shot := ShotRecording.new()
	for index: int in points:
		shot.add_point(index, Vector3.ZERO)
	return shot
