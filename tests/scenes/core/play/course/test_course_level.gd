extends GdUnitTestSuite
## CourseLevel: it knows the way to it from each course level it can come from. CRS-01.


func test_it_finds_the_way_from_a_course_level() -> void:
	var from_dusk := CourseTransition.new(&"dusk")
	var course_level := CourseLevel.new(
		&"last", &"last_light", [CourseTransition.new(&"hard"), from_dusk]
	)

	assert_object(course_level.way_from(&"dusk")).is_same(from_dusk)


func test_there_is_no_way_from_a_course_level_it_does_not_name() -> void:
	var course_level := CourseLevel.new(&"last", &"last_light", [CourseTransition.new(&"hard")])

	assert_object(course_level.way_from(&"stair")).is_null()
