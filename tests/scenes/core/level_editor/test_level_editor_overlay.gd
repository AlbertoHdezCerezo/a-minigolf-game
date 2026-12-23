extends GdUnitTestSuite
## LevelEditorOverlay: it keeps what it is told to draw and lets the mouse through.


func test_it_lets_the_mouse_through() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())

	assert_int(overlay.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_it_keeps_the_cursor_the_marks_and_their_note() -> void:
	var overlay: LevelEditorOverlay = auto_free(LevelEditorOverlay.new())
	add_child(overlay)
	var square := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])

	overlay.cursor = square
	overlay.show_marks([square, square], Color.RED, "2 tiles outside the phone")
	await get_tree().process_frame

	assert_int(overlay.cursor.size()).is_equal(4)
	assert_int(overlay.get_marks().size()).is_equal(2)
	assert_str(overlay.get_note()).is_equal("2 tiles outside the phone")
