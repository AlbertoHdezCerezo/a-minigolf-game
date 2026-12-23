extends GdUnitTestSuite
## Cursors: every shape the game uses has a picture and a hot spot inside it, and the game
## shows the closed hand while something is dragged.


func after_test() -> void:
	Cursors.show_over_game(Input.CURSOR_ARROW)


func test_every_shape_has_a_picture_with_its_hot_spot_inside() -> void:
	for shape: Input.CursorShape in Cursors.PICTURES:
		var picture: Texture2D = Cursors.PICTURES[shape]

		assert_bool(Cursors.HOT_SPOTS.has(shape)).is_true()
		(
			assert_bool(Rect2(Vector2.ZERO, picture.get_size()).has_point(Cursors.HOT_SPOTS[shape]))
			. is_true()
		)


func test_the_pictures_are_small_enough_for_every_platform() -> void:
	# Some systems show no pointer larger than 32 pixels, and the hot spots are for this size.
	for shape: Input.CursorShape in Cursors.PICTURES:
		assert_vector(Cursors.PICTURES[shape].get_size()).is_equal(Vector2(32.0, 32.0))


func test_the_tip_of_the_pointer_and_of_the_finger_is_on_the_picture() -> void:
	for shape: Input.CursorShape in [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND]:
		var image: Image = Cursors.PICTURES[shape].get_image()
		var tip: Vector2i = Cursors.HOT_SPOTS[shape]

		assert_float(image.get_pixelv(tip).a).is_greater(0.5)


func test_a_drag_shows_the_closed_hand_and_letting_go_the_pointer() -> void:
	Cursors.show_dragging(true)
	assert_int(Cursors.shown).is_equal(Input.CURSOR_DRAG)

	Cursors.show_dragging(false)
	assert_int(Cursors.shown).is_equal(Input.CURSOR_ARROW)
