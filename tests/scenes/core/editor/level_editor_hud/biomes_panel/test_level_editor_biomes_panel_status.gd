extends GdUnitTestSuite
## LevelEditorBiomesPanelStatus: it keeps the changes not saved of each biome, the part
## and the colour picked, and announces every change. EDIT-13, ARC-21.

var _status: LevelEditorBiomesPanelStatus
var _changes: Array[bool] = []


func before_test() -> void:
	_status = LevelEditorBiomesPanelStatus.new()
	_changes = []
	_status.changed.connect(func() -> void: _changes.append(true))


func test_it_keeps_a_draft_for_each_biome() -> void:
	var dusk := BiomeConfig.new()
	var dawn := BiomeConfig.new()

	_status.set_draft(&"dusk", dusk)
	_status.set_draft(&"dawn", dawn)

	assert_object(_status.drafts[&"dusk"]).is_same(dusk)
	assert_object(_status.drafts[&"dawn"]).is_same(dawn)
	assert_int(_changes.size()).is_equal(2)


func test_a_draft_given_again_announces_what_was_changed_in_it() -> void:
	var dusk := BiomeConfig.new()
	_status.set_draft(&"dusk", dusk)

	_status.set_draft(&"dusk", dusk)

	assert_int(_changes.size()).is_equal(2)


func test_a_draft_dropped_is_gone_and_the_others_stay() -> void:
	_status.set_draft(&"dusk", BiomeConfig.new())
	_status.set_draft(&"dawn", BiomeConfig.new())

	_status.drop_draft(&"dusk")

	assert_array(_status.drafts.keys()).is_equal([&"dawn"])
	assert_int(_changes.size()).is_equal(3)


func test_dropping_a_draft_that_is_not_there_announces_nothing() -> void:
	_status.drop_draft(&"dusk")

	assert_array(_changes).is_empty()


func test_the_part_and_the_colour_picked_are_announced() -> void:
	_status.picked_section = 2
	_status.picked_colour = &"sky/top_color"

	assert_int(_changes.size()).is_equal(2)
