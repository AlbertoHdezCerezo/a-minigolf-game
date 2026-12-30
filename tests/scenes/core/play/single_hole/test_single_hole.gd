extends GdUnitTestSuite
## SingleHole: it lists the levels of the Journey first and in its order, then the rest by name; it
## has the one picked played alone, and keeps its result; and a locked one opens once the Journey
## completes it. MODE-03, MODE-04, SAVE-02, ARC-30.

const SavedFolder := preload("res://tests/utils/scripts/saved_folder.gd")
const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")
const COURSE_LOOP: PackedScene = preload("res://scenes/core/play/course_loop/course_loop.tscn")
const FOLDER: String = "user://test_single_hole"
const LEVELS: String = FOLDER + "/made_levels"
## Two that ship, which a course loop can play.
const FIRST: StringName = &"tower_stair"
const SECOND: StringName = &"stair_at_dusk"

var _progress: Progress


func before_test() -> void:
	_progress = Progress.new(FOLDER)


func after_test() -> void:
	SavedFolder.remove(FOLDER)


func test_the_levels_of_the_journey_come_first_and_the_rest_by_name() -> void:
	var library: LevelLibrary = (
		MadeLevels
		. library_of(
			[
				MadeLevels.level(&"a", "Zebra"),
				MadeLevels.level(&"b", "Alder"),
				MadeLevels.level(&"c", "Second"),
				MadeLevels.level(&"d", "First"),
			],
			LEVELS
		)
	)

	var single_hole := SingleHole.new(_progress, [&"d", &"c"], library)

	assert_array(_names(single_hole)).is_equal(["First", "Second", "Alder", "Zebra"])


func test_a_level_of_the_journey_that_is_not_there_is_left_out() -> void:
	var library: LevelLibrary = MadeLevels.library_of([MadeLevels.level(&"a", "Only")], LEVELS)

	var single_hole := SingleHole.new(_progress, [&"gone", &"a"], library)

	assert_array(_names(single_hole)).is_equal(["Only"])


func test_a_level_that_cannot_be_read_is_left_out() -> void:
	var library: LevelLibrary = MadeLevels.library_of([MadeLevels.level(&"a", "Only")], LEVELS)
	var file: FileAccess = FileAccess.open(LEVELS.path_join("broken.json"), FileAccess.WRITE)
	file.store_string("{")
	file.close()

	assert_array(_names(SingleHole.new(_progress, [], library))).is_equal(["Only"])


func test_the_level_picked_is_played_alone() -> void:
	var single_hole := SingleHole.new(_progress)

	var course: Course = single_hole.start(SECOND)[CourseLoop.COURSE]

	assert_int(course.levels.size()).is_equal(1)
	assert_str(course.first().level).is_equal(SECOND)


func test_it_knows_which_of_its_levels_is_in_place() -> void:
	var course_loop: CourseLoop = auto_free(COURSE_LOOP.instantiate())
	add_child(course_loop)
	var single_hole := SingleHole.new(_progress)
	course_loop.start({CourseLoop.COURSE: Course.of_one(SECOND)})
	assert_bool(single_hole.is_in_place(SECOND, course_loop)).is_false()

	course_loop.start(single_hole.start(SECOND))

	assert_bool(single_hole.is_in_place(SECOND, course_loop)).is_true()
	assert_bool(single_hole.is_in_place(FIRST, course_loop)).is_false()


func test_a_result_is_listed_and_kept_and_unlocks_nothing() -> void:
	var single_hole := SingleHole.new(_progress)

	single_hole.level_ended(CourseLevel.new(FIRST, FIRST), LevelResult.new(3, 20.0, true))

	for listing: LevelListing in single_hole.listings():
		if listing.level.id == FIRST:
			assert_int(listing.best[0].shots).is_equal(3)
	var saved := Progress.new(FOLDER)
	assert_int(saved.of_level(FIRST).best.size()).is_equal(1)
	assert_bool(saved.of_level(FIRST).is_unlocked).is_false()
	assert_object(saved.of_course(Journey.ID).current()).is_null()


func test_a_locked_level_opens_once_the_journey_completes_it() -> void:
	var library: LevelLibrary = MadeLevels.library_of(
		[MadeLevels.level(FIRST, "Locked", true)], LEVELS
	)
	var journey := Journey.new(_progress)
	var single_hole := SingleHole.new(_progress, journey.level_ids(), library)
	assert_bool(single_hole.listings()[0].is_open()).is_false()

	journey.level_ended(CourseLevel.new(FIRST, FIRST), LevelResult.new(3, 20.0, true))

	assert_bool(single_hole.listings()[0].is_open()).is_true()


func _names(single_hole: SingleHole) -> Array[String]:
	var names: Array[String] = []
	for listing: LevelListing in single_hole.listings():
		names.append(listing.level.name)
	return names
