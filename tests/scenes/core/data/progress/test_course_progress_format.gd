extends GdUnitTestSuite
## CourseProgressFormat: the progress of a course is written and read back the same, with the score
## of each level that is over and, for the one being played, where the ball lies and the replay so
## far; a field left out has its usual value; a text that breaks the format is refused with a
## reason; and a file of version 1 is still read. SAVE-01, SAVE-03, ARC-41.

const RUN: String = '{ "version": 2, "results": [%s], "current": %s }'
const OLD: String = '{ "version": 1, "levels": [%s] }'
const FIRST: String = '{ "id": "first" }'
const BALL: Vector3 = Vector3(0.125, 0.8, -1.3)
const WITHIN: Vector3 = Vector3.ONE * 0.00001
const SHOT: String = '{ "points": [[0, 0.1, 0.8, 0.3]], "bumps": [[0, 0.1, 0.8, 0.3, -1, 0, 0]] }'

var _format := CourseProgressFormat.new()


func test_the_progress_is_read_as_it_was_written() -> void:
	var progress := CourseProgress.new()
	progress.results.put(&"first", LevelResult.new(5, 31.5, false))
	progress.results.put(&"second", LevelResult.new(2, 14.5, true, 1160))
	progress.current = LevelProgress.new(&"third")
	progress.current.shots = 2
	progress.current.seconds = 6.25
	progress.current.ball_position = BALL
	progress.current.replay = LevelReplay.new("abc")
	progress.current.replay.shots = [_shot(), _shot()]

	var read: CourseProgress = _format.parse(_format.to_text(progress)).value

	assert_array(read.results.levels.keys()).is_equal([&"first", &"second"])
	var first: LevelResult = read.results.levels[&"first"]
	assert_bool(first.is_completed).is_false()
	assert_int(first.shots).is_equal(5)
	assert_float(first.seconds).is_equal_approx(31.5, 0.001)
	var second: LevelResult = read.results.levels[&"second"]
	assert_bool(second.is_completed).is_true()
	assert_int(second.score).is_equal(1160)
	assert_object(second.replay).is_null()
	assert_str(read.current.course_level).is_equal("third")
	assert_int(read.current.shots).is_equal(2)
	assert_float(read.current.seconds).is_equal_approx(6.25, 0.001)
	assert_vector(read.current.ball_position).is_equal_approx(BALL, WITHIN)
	assert_str(read.current.replay.hole_fingerprint).is_equal("abc")
	assert_int(read.current.replay.shots.size()).is_equal(2)


func test_a_run_that_is_over_has_no_level_under_way() -> void:
	var progress := CourseProgress.new()
	progress.results.put(&"first", LevelResult.new(2, 14.5, true, 1160))

	var read: CourseProgress = _format.parse(_format.to_text(progress)).value

	assert_object(read.current).is_null()
	assert_int(read.results.levels.size()).is_equal(1)


func test_a_replay_too_long_to_save_is_left_out_with_the_place_of_the_ball() -> void:
	var progress := CourseProgress.new()
	progress.current = LevelProgress.new(&"first")
	progress.current.shots = 60
	progress.current.ball_position = BALL
	progress.current.replay = LevelReplay.new("abc")
	for i: int in LevelProgress.MAX_REPLAY_SHOTS + 1:
		progress.current.replay.shots.append(_shot())

	var read: CourseProgress = _format.parse(_format.to_text(progress)).value

	assert_int(read.current.shots).is_equal(60)
	assert_object(read.current.replay).is_null()
	assert_vector(read.current.ball_position).is_equal(Vector3.ZERO)


func test_what_is_left_out_has_its_usual_value() -> void:
	var progress: CourseProgress = _format.parse(RUN % [FIRST, '{ "id": "second" }']).value

	var first: LevelResult = progress.results.levels[&"first"]
	assert_bool(first.is_completed).is_false()
	assert_int(first.shots).is_equal(0)
	assert_int(first.score).is_equal(0)
	assert_str(progress.current.course_level).is_equal("second")
	assert_int(progress.current.shots).is_equal(0)
	assert_object(progress.current.replay).is_null()


func test_a_text_that_breaks_the_format_is_refused_with_a_reason(
	text: String,
	_test_parameters := [
		['{ "version": 3 }'],
		['{ "version": 2, "course": "journey" }'],
		['{ "version": 2, "levels": [] }'],
		['{ "version": 2, "results": 3 }'],
		['{ "version": 2, "current": 3 }'],
		[RUN % ["3", FIRST]],
		[RUN % ['{ "completed": true }', FIRST]],
		[RUN % ['{ "id": "../first" }', FIRST]],
		[RUN % ['{ "id": "first", "state": "completed" }', FIRST]],
		[RUN % ['{ "id": "first", "completed": "yes" }', FIRST]],
		[RUN % ['{ "id": "first", "score": -1 }', FIRST]],
		[RUN % ['{ "id": "first", "shots": -1 }', FIRST]],
		[RUN % ['{ "id": "first", "seconds": "3" }', FIRST]],
		[RUN % ["", '{ "shots": 2 }']],
		[RUN % ["", '{ "id": "first", "score": 3 }']],
		[RUN % ["", '{ "id": "first", "shots": -1 }']],
		[RUN % ["", '{ "id": "first", "ball": [0, 0, 0] }']],
		[RUN % ["", '{ "id": "first", "replay": { "hole": "abc" } }']],
		[RUN % ["", '{ "id": "first", "ball": [0, 0], "replay": { "hole": "abc" } }']],
		[RUN % ["", '{ "id": "first", "ball": [0, 0, "0"], "replay": { "hole": "abc" } }']],
		[RUN % ["", '{ "id": "first", "ball": [0, 0, 1e999], "replay": { "hole": "abc" } }']],
		[RUN % ["", '{ "id": "first", "ball": [0, 0, 0], "replay": { "hole": 3 } }']],
		[
			(
				RUN
				% [
					"",
					'{ "id": "first", "ball": [0, 0, 0], "replay": { "hole": "abc", "shots": [3] } }'
				]
			)
		],
		[OLD % "3"],
		['{ "version": 1, "levels": 3 }'],
		['{ "version": 1, "results": [] }'],
		[OLD % '{ "state": "playing" }'],
		[OLD % '{ "id": "first", "score": 3 }'],
		[OLD % '{ "id": "first", "state": "won" }'],
		[OLD % '{ "id": "first", "state": 1 }'],
		[OLD % '{ "id": "first", "shots": -1 }'],
		[OLD % '{ "id": "first", "seconds": "3" }'],
		[OLD % '{ "id": "first", "ball": [0, 0, 0] }'],
		[OLD % '{ "id": "first", "best_shot": 3 }'],
		[OLD % '{ "id": "first", "hole": "abc" }'],
		[OLD % '{ "id": "first", "hole": "abc", "ball": [0, 0] }'],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()


func test_a_file_from_before_keeps_the_levels_that_were_over_without_a_score() -> void:
	var levels: String = (
		'{ "id": "first", "state": "completed", "shots": 2, "seconds": 14.5 },'
		+ '{ "id": "second", "state": "failed", "shots": 5, "seconds": 31.5 },'
		+ '{ "id": "rescue" }'
	)

	var progress: CourseProgress = _format.parse(OLD % levels).value

	assert_array(progress.results.levels.keys()).is_equal([&"first", &"second"])
	var first: LevelResult = progress.results.levels[&"first"]
	assert_bool(first.is_completed).is_true()
	assert_int(first.shots).is_equal(2)
	assert_float(first.seconds).is_equal_approx(14.5, 0.001)
	assert_int(first.score).is_equal(0)
	assert_bool(progress.results.levels[&"second"].is_completed).is_false()
	assert_str(progress.current.course_level).is_equal("rescue")
	assert_object(progress.current.replay).is_null()


func test_a_file_from_before_brings_its_best_shot_as_a_replay_of_one_shot() -> void:
	var level: String = (
		'{ "id": "first", "state": "playing", "shots": 3, "seconds": 6.0,'
		+ ' "ball": [0.125, 0.8, -1.3], "hole": "abc", "best_shot": %s }' % SHOT
	)

	var reached: LevelProgress = _format.parse(OLD % level).value.current

	assert_int(reached.shots).is_equal(3)
	assert_vector(reached.ball_position).is_equal_approx(BALL, WITHIN)
	assert_str(reached.replay.hole_fingerprint).is_equal("abc")
	assert_int(reached.replay.shots.size()).is_equal(1)
	assert_int(reached.replay.shots[0].bumps.size()).is_equal(1)


func test_a_file_from_before_with_no_best_shot_has_a_replay_with_none() -> void:
	var level: String = '{ "id": "first", "shots": 1, "ball": [0, 0, 0], "hole": "abc" }'

	var reached: LevelProgress = _format.parse(OLD % level).value.current

	assert_str(reached.replay.hole_fingerprint).is_equal("abc")
	assert_array(reached.replay.shots).is_empty()


func test_a_finished_run_from_before_has_no_level_under_way() -> void:
	var progress: CourseProgress = (
		_format.parse(OLD % '{ "id": "first", "state": "completed" }').value
	)

	assert_object(progress.current).is_null()
	assert_int(progress.results.levels.size()).is_equal(1)


func test_a_file_from_before_is_written_again_as_the_format_of_today() -> void:
	var progress: CourseProgress = _format.parse(OLD % '{ "id": "first", "shots": 2 }').value

	var text: String = _format.to_text(progress)

	assert_str(text).contains('"version": %d' % CourseProgressFormat.VERSION)
	assert_int(_format.parse(text).value.current.shots).is_equal(2)


func _shot() -> ShotRecording:
	var shot := ShotRecording.new()
	shot.add_point(0.0, BALL)
	return shot
