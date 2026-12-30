extends GdUnitTestSuite
## LevelListing: a level is new until it has a record, also one of a failed level; a locked one is
## closed until its record says it was unlocked. FRONT-04, MODE-04, SAVE-02.

const MadeLevels := preload("res://tests/utils/scripts/made_levels.gd")


func test_a_level_never_played_is_new() -> void:
	var listing := LevelListing.new(MadeLevels.level(&"one", "One"))

	assert_int(listing.state).is_equal(LevelListing.State.NEW)
	assert_bool(listing.is_open()).is_true()
	assert_array(listing.best).is_empty()


func test_a_level_that_was_only_failed_is_played_and_has_no_results() -> void:
	var listing := LevelListing.new(MadeLevels.level(&"one", "One"), LevelRecord.new())

	assert_int(listing.state).is_equal(LevelListing.State.PLAYED)
	assert_array(listing.best).is_empty()


func test_it_has_the_best_results_of_its_record() -> void:
	var record := LevelRecord.new()
	record.add(LevelResult.new(3, 20.0, true))

	var listing := LevelListing.new(MadeLevels.level(&"one", "One"), record)

	assert_int(listing.best[0].shots).is_equal(3)


func test_a_locked_level_is_closed_until_it_is_unlocked() -> void:
	var record := LevelRecord.new()
	var listing := LevelListing.new(MadeLevels.level(&"one", "One", true), record)
	assert_int(listing.state).is_equal(LevelListing.State.LOCKED)
	assert_bool(listing.is_open()).is_false()

	record.is_unlocked = true

	assert_int(listing.state).is_equal(LevelListing.State.PLAYED)
	assert_bool(listing.is_open()).is_true()


func test_a_locked_level_never_played_is_closed() -> void:
	var listing := LevelListing.new(MadeLevels.level(&"one", "One", true))

	assert_int(listing.state).is_equal(LevelListing.State.LOCKED)
