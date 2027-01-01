extends GdUnitTestSuite
## CourseResult: the results of the levels of a course in the order played; a level played again
## takes what came after it away. SAVE-01, ARC-41.

var _results: CourseResult


func before_test() -> void:
	_results = CourseResult.new(&"journey")
	for id: StringName in [&"first", &"second", &"third"]:
		_results.put(id, LevelResult.new(3, 20.0, true))


func test_it_says_which_course_it_is_the_result_of() -> void:
	assert_str(_results.course).is_equal("journey")


func test_the_results_are_kept_in_the_order_played() -> void:
	assert_array(_results.levels.keys()).is_equal([&"first", &"second", &"third"])


func test_a_level_played_again_is_the_last_one_played() -> void:
	var again := LevelResult.new(1, 9.0, true)

	_results.put(&"second", again)

	assert_array(_results.levels.keys()).is_equal([&"first", &"second"])
	assert_object(_results.levels[&"second"]).is_same(again)
