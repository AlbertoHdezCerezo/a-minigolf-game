extends GdUnitTestSuite
## LevelEditorBiomesPanelStatus: it keeps the part picked, and announces it. EDIT-13, ARC-21.


func test_the_part_picked_is_announced() -> void:
	var status := LevelEditorBiomesPanelStatus.new()
	var changes: Array[bool] = []
	status.changed.connect(func() -> void: changes.append(true))

	status.picked_section = 2

	assert_int(changes.size()).is_equal(1)
