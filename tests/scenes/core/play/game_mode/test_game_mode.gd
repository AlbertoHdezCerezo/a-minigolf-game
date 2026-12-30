extends GdUnitTestSuite
## GameMode: it knows whether a course loop has its course in place. ARC-30.

const COURSE_LOOP: PackedScene = preload("res://scenes/core/play/course_loop/course_loop.tscn")
const LEVEL: StringName = &"tower_stair"


class FakeMode:
	extends GameMode

	func _init(course: Course) -> void:
		_course = course

	func level_ended(_played: CourseLevel, _result: LevelResult) -> void:
		pass


var _course_loop: CourseLoop


func before_test() -> void:
	_course_loop = auto_free(COURSE_LOOP.instantiate())
	add_child(_course_loop)


func test_it_is_played_while_its_course_is_in_place() -> void:
	var course: Course = Course.of_one(LEVEL)
	var mode := FakeMode.new(course)
	assert_bool(mode.is_played_by(_course_loop)).is_false()

	_course_loop.start({CourseLoop.COURSE: course})
	assert_bool(mode.is_played_by(_course_loop)).is_true()

	_course_loop.start({CourseLoop.COURSE: Course.of_one(LEVEL)})
	assert_bool(mode.is_played_by(_course_loop)).is_false()


func test_with_no_course_it_is_never_played() -> void:
	assert_bool(FakeMode.new(null).is_played_by(_course_loop)).is_false()
