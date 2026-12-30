extends GdUnitTestSuite
## CourseFormat: a course is written as readable JSON and read back the same; a text that
## breaks the format is refused whole, with a reason. CRS-04.

const JOURNEY: String = """{
	"version": 1,
	"name": "Journey",
	"levels": [
		{ "id": "stair", "level": "tower_stair" },
		{ "id": "hard", "level": "tower_stair_5", "from": [
			{ "id": "stair", "when": [{ "kind": "shots_at_most", "shots": 3 }, \
{ "kind": "time_at_most", "seconds": 40.5 }] }
		] },
		{ "id": "last", "level": "last_light", "from": [
			{ "id": "stair", "when": [{ "kind": "failed" }] },
			{ "id": "hard" }
		] }
	]
}
"""
const LEVELS: String = '{ "version": 1, "levels": [%s] }'
const WAYS: String = (
	'{ "version": 1, "levels": [{ "id": "a", "level": "x" }, '
	+ '{ "id": "b", "level": "y", "from": [%s] }] }'
)
const WHEN: String = (
	'{ "version": 1, "levels": [{ "id": "a", "level": "x" }, '
	+ '{ "id": "b", "level": "y", "from": [{ "id": "a", "when": [%s] }] }] }'
)


## A kind of condition the format does not know.
class Unknown:
	extends CourseLevelTransitionCondition

	func holds_for(_result: LevelResult) -> bool:
		return true


var _format := CourseFormat.new()


func test_a_course_file_is_read() -> void:
	var course: Course = _format.parse(JOURNEY).value

	assert_str(course.name).is_equal("Journey")
	assert_int(course.levels.size()).is_equal(3)
	var hard: CourseLevel = course.levels[1]
	assert_str(hard.id).is_equal("hard")
	assert_str(hard.level).is_equal("tower_stair_5")
	var by_shots: ShotsAtMostTransitionCondition = hard.way_from(&"stair").conditions[0]
	assert_int(by_shots.shots).is_equal(3)
	var by_time: TimeAtMostTransitionCondition = hard.way_from(&"stair").conditions[1]
	assert_float(by_time.seconds).is_equal_approx(40.5, 0.001)
	var last: CourseLevel = course.levels[2]
	assert_object(last.way_from(&"stair").conditions[0]).is_instanceof(FailedTransitionCondition)
	assert_array(last.way_from(&"hard").conditions).is_empty()


func test_a_course_is_written_as_it_was_read() -> void:
	assert_str(_format.to_text(_format.parse(JOURNEY).value)).is_equal(JOURNEY)


func test_a_level_can_come_from_one_listed_later() -> void:
	var text: String = (
		LEVELS % '{ "id": "b", "level": "y", "from": [{ "id": "a" }] }, { "id": "a", "level": "x" }'
	)

	var course: Course = _format.parse(text).value

	assert_str(course.first().id).is_equal("a")


func test_a_condition_of_an_unknown_kind_is_not_written_as_one_that_reads() -> void:
	var course := Course.new()
	course.levels = [
		CourseLevel.new(&"a", &"x"),
		CourseLevel.new(&"b", &"y", [CourseTransition.new(&"a", [Unknown.new()])]),
	]

	assert_str(_format.parse(_format.to_text(course)).error).contains("kind of a condition")


func test_a_course_of_too_many_levels_is_refused() -> void:
	var levels := PackedStringArray()
	for index: int in CourseFormat.MAX_LEVELS + 1:
		levels.append('{ "id": "l%d", "level": "x" }' % index)

	assert_str(_format.parse(LEVELS % ", ".join(levels)).error).contains("at most")


func test_a_level_with_too_many_ways_is_refused() -> void:
	var ways := PackedStringArray()
	for index: int in CourseFormat.MAX_LEVELS + 1:
		ways.append('{ "id": "l%d" }' % index)

	assert_str(_format.parse(WAYS % ", ".join(ways)).error).contains("at most")


func test_a_broken_text_is_refused_with_a_reason(
	text: String,
	reason: String,
	_test_parameters := [
		["{", "Not JSON"],
		['{ "version": 2, "levels": [] }', "version 1"],
		['{ "version": 1 }', "levels is a list"],
		['{ "version": 1, "levels": 3 }', "levels is a list"],
		['{ "version": 1, "levels": [], "par": 3 }', "A course holds only"],
		['{ "version": 1, "name": 4, "levels": [] }', "name"],
		['{ "version": 1, "name": "%s", "levels": [] }' % "a".repeat(65), "name"],
		[LEVELS % "3", "Course level 1"],
		[LEVELS % '{ "level": "x" }', "Course level 1"],
		[LEVELS % '{ "id": "../a", "level": "x" }', "Course level 1"],
		[LEVELS % '{ "id": "a", "level": "x", "par": 3 }', "holds only id, level, from"],
		[LEVELS % '{ "id": "a" }', "a: level is the id"],
		[LEVELS % '{ "id": "a", "level": "x" }, { "id": "a", "level": "y" }', "Two course levels"],
		[LEVELS % '{ "id": "a", "level": "x", "from": 3 }', "from is a list"],
		[WAYS % "3", "a way is an object"],
		[WAYS % '{ "id": "a", "if": [] }', "a way is an object"],
		[WAYS % '{ "id": "a" }, { "id": "a" }', "two ways come from a"],
		[WAYS % '{ "id": "c" }', "no course level c"],
		[WAYS % '{ "id": "a", "when": 3 }', "when is a list"],
		[WHEN % ", ".join(["3", "3", "3", "3", "3", "3", "3", "3", "3"]), "at most 8"],
		[WHEN % "3", "kind of a condition"],
		[WHEN % '{ "kind": "holes_at_most" }', "kind of a condition"],
		[WHEN % '{ "kind": "failed", "shots": 3 }', "failed holds only"],
		[WHEN % '{ "kind": "shots_at_most" }', "shots_at_most holds only"],
		[WHEN % '{ "kind": "shots_at_most", "shots": 0 }', "from 1"],
		[WHEN % '{ "kind": "shots_at_most", "shots": 2.5 }', "whole number"],
		[WHEN % '{ "kind": "shots_at_most", "shots": 1001 }', "to 1000"],
		[WHEN % '{ "kind": "shots_at_most", "shots": 3, "seconds": 4 }', "holds only shots"],
		[WHEN % '{ "kind": "time_at_most", "seconds": 0 }', "over 0"],
		[WHEN % '{ "kind": "time_at_most", "seconds": 3601 }', "up to 3600"],
		[WHEN % '{ "kind": "time_at_most", "seconds": "9" }', "a number"],
		[WHEN % '{ "kind": "time_at_most", "seconds": 9, "shots": 1 }', "holds only seconds"],
	]
) -> void:
	var parsed: Parsed = _format.parse(text)

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)
