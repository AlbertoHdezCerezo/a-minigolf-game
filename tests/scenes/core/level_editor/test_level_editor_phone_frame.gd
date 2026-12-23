extends GdUnitTestSuite
## LevelEditorPhoneFrame: it draws over the view without taking the mouse, and draws again
## when the phone moves.


func test_it_lets_the_mouse_through() -> void:
	var frame: LevelEditorPhoneFrame = auto_free(LevelEditorPhoneFrame.new())

	assert_int(frame.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_it_keeps_where_the_phone_is() -> void:
	var frame: LevelEditorPhoneFrame = auto_free(LevelEditorPhoneFrame.new())
	add_child(frame)

	frame.phone = Rect2(10.0, 20.0, 306.0, 664.0)

	assert_vector(frame.phone.size).is_equal(Vector2(306.0, 664.0))
