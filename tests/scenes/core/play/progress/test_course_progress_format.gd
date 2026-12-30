extends GdUnitTestSuite
## CourseProgressFormat: the progress of a course is written and read back the same, with where the
## ball lies in the level being played; a field left out has its usual value, and a text that breaks
## the format is refused with a reason. SAVE-01, SAVE-03.

const LEVELS: String = '{ "version": 1, "levels": [%s] }'
const BALL: Vector3 = Vector3(0.125, 0.8, -1.3)
const WITHIN: Vector3 = Vector3.ONE * 0.00001

var _format := CourseProgressFormat.new()


func test_the_progress_is_read_as_it_was_written() -> void:
	var first := LevelProgress.new(&"first")
	first.state = LevelProgress.State.FAILED
	first.shots = 5
	first.seconds = 31.5
	var second := LevelProgress.new(&"second")
	second.shots = 2
	second.seconds = 6.25
	second.ball_position = BALL
	second.hole_fingerprint = "abc"
	second.best_shot = ShotRecording.new()
	second.best_shot.add_point(0.0, BALL)
	var progress := CourseProgress.new()
	progress.levels = [first, second]

	var read: CourseProgress = _format.parse(_format.to_text(progress)).value

	assert_int(read.levels.size()).is_equal(2)
	assert_str(read.levels[0].course_level).is_equal("first")
	assert_int(read.levels[0].state).is_equal(LevelProgress.State.FAILED)
	assert_int(read.levels[0].shots).is_equal(5)
	assert_float(read.levels[0].seconds).is_equal_approx(31.5, 0.001)
	assert_int(read.current().shots).is_equal(2)
	assert_vector(read.current().ball_position).is_equal_approx(BALL, WITHIN)
	assert_str(read.current().hole_fingerprint).is_equal("abc")
	assert_int(read.current().best_shot.points.size()).is_equal(1)
	assert_object(read.levels[0].best_shot).is_null()


func test_what_is_left_out_has_its_usual_value() -> void:
	var progress: CourseProgress = _format.parse(LEVELS % '{ "id": "first" }').value

	assert_str(progress.current().course_level).is_equal("first")
	assert_int(progress.current().shots).is_equal(0)
	assert_str(progress.current().hole_fingerprint).is_empty()
	assert_object(progress.current().best_shot).is_null()


func test_a_text_that_breaks_the_format_is_refused_with_a_reason(
	text: String,
	_test_parameters := [
		['{ "version": 2 }'],
		['{ "version": 1, "course": "journey" }'],
		['{ "version": 1, "levels": 3 }'],
		[LEVELS % "3"],
		[LEVELS % '{ "state": "playing" }'],
		[LEVELS % '{ "id": "../first" }'],
		[LEVELS % '{ "id": "first", "score": 3 }'],
		[LEVELS % '{ "id": "first", "state": "won" }'],
		[LEVELS % '{ "id": "first", "state": 1 }'],
		[LEVELS % '{ "id": "first", "shots": -1 }'],
		[LEVELS % '{ "id": "first", "seconds": "3" }'],
		[LEVELS % '{ "id": "first", "ball": [0, 0, 0] }'],
		[LEVELS % '{ "id": "first", "best_shot": 3 }'],
		[LEVELS % '{ "id": "first", "hole": "abc" }'],
		[LEVELS % '{ "id": "first", "hole": "abc", "ball": [0, 0] }'],
		[LEVELS % '{ "id": "first", "hole": "abc", "ball": [0, 0, "0"] }'],
		[LEVELS % '{ "id": "first", "hole": "abc", "ball": [0, 0, 1e999] }'],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()
