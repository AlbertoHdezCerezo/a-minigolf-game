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


func test_its_corners_are_as_round_as_the_design_for_a_phone_of_the_design_size() -> void:
	var frame: LevelEditorPhoneFrame = auto_free(LevelEditorPhoneFrame.new())

	frame.phone = Rect2(487.0, 56.0, 306.0, 664.0)
	assert_float(frame.get_corner_radius()).is_equal_approx(30.0, 0.001)

	frame.phone = Rect2(0.0, 0.0, 153.0, 332.0)
	assert_float(frame.get_corner_radius()).is_equal_approx(15.0, 0.001)


func test_it_takes_the_ink_and_the_shade_of_a_play_test() -> void:
	var frame: LevelEditorPhoneFrame = auto_free(LevelEditorPhoneFrame.new())

	frame.ink = LevelEditorLook.DARK_INK
	frame.is_playing = true
	frame.shade = Color.NAVY_BLUE

	assert_bool(frame.ink.is_equal_approx(LevelEditorLook.DARK_INK)).is_true()
	assert_bool(frame.is_playing).is_true()
	assert_bool(frame.shade.is_equal_approx(Color.NAVY_BLUE)).is_true()
