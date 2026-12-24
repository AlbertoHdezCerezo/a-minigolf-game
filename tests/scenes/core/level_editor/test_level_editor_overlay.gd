extends GdUnitTestSuite
## LevelEditorOverlay: it keeps what it is told to draw (the cursor, the marks with their
## note, the block of a drag and a tool's guides) and lets the mouse through.


func test_it_lets_the_mouse_through() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())

	assert_int(overlay.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_it_keeps_the_cursor_the_marks_and_their_note() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())
	add_child(overlay)
	var square := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])

	overlay.cursor = square
	assert_bool(overlay.are_marks_wrong()).is_false()
	overlay.show_marks([square, square], true, "2 tiles are outside the phone")
	await get_tree().process_frame

	assert_int(overlay.cursor.size()).is_equal(4)
	assert_int(overlay.get_marks().size()).is_equal(2)
	assert_bool(overlay.are_marks_wrong()).is_true()
	assert_str(overlay.get_note()).is_equal("2 tiles are outside the phone")


func test_the_note_is_written_where_it_is_asked() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())
	add_child(overlay)
	var square := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	assert_int(overlay.get_note_place()).is_equal(LevelEditorOverlay.NotePlace.BESIDE)

	for place: LevelEditorOverlay.NotePlace in [
		LevelEditorOverlay.NotePlace.CHIP, LevelEditorOverlay.NotePlace.BAR
	]:
		overlay.show_marks([square], false, "No ground", place)
		await get_tree().process_frame

		assert_int(overlay.get_note_place()).is_equal(place)


func test_it_keeps_the_block_of_a_drag_until_it_is_told_there_is_none() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())
	add_child(overlay)
	var block := PackedVector2Array(
		[Vector2(0, 0), Vector2(40, 20), Vector2(0, 40), Vector2(-40, 20)]
	)
	var lines := PackedVector2Array([Vector2(20, 10), Vector2(-20, 30)])

	overlay.show_selection(block, lines, "Remove 2 × 1", true)
	await get_tree().process_frame

	assert_int(overlay.get_selection().size()).is_equal(4)
	assert_str(overlay.get_selection_note()).is_equal("Remove 2 × 1")

	overlay.show_selection(PackedVector2Array())
	await get_tree().process_frame

	assert_int(overlay.get_selection().size()).is_equal(0)


func test_it_keeps_a_tools_guides_until_it_is_told_there_are_none() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())
	add_child(overlay)
	var edge := PackedVector2Array([Vector2(0, 0), Vector2(40, 20)])
	var outline := PackedVector2Array([Vector2(0, 0), Vector2(40, 20), Vector2(0, 40)])
	# An outline that crosses itself, as a ramp bent tight can, is drawn too.
	var crossed := PackedVector2Array(
		[Vector2(0, 0), Vector2(40, 40), Vector2(40, 0), Vector2(0, 40)]
	)

	overlay.show_guides(edge + edge, edge, [outline, crossed], PackedVector2Array([Vector2(9, 9)]))
	overlay.show_guide_areas([outline], [outline, crossed])
	await get_tree().process_frame

	assert_int(overlay.get_guides().size()).is_equal(4)
	assert_int(overlay.get_strong_guides().size()).is_equal(2)
	assert_int(overlay.get_guide_outlines().size()).is_equal(2)
	assert_int(overlay.get_guide_removals().size()).is_equal(1)
	assert_int(overlay.get_guide_areas().size()).is_equal(1)
	assert_int(overlay.get_faint_guide_areas().size()).is_equal(2)

	overlay.show_guides()
	overlay.show_guide_areas()
	await get_tree().process_frame

	assert_int(overlay.get_guides().size()).is_equal(0)
	assert_int(overlay.get_strong_guides().size()).is_equal(0)
	assert_array(overlay.get_guide_outlines()).is_empty()
	assert_int(overlay.get_guide_removals().size()).is_equal(0)
	assert_array(overlay.get_guide_areas()).is_empty()
	assert_array(overlay.get_faint_guide_areas()).is_empty()
