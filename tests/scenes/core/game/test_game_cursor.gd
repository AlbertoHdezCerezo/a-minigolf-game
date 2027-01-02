extends GdUnitTestSuite
## GameCursor: the pointer is full size in a window as wide as the screen, smaller in a
## narrower one and never under its smallest size; its picture is resized to that share,
## and the tip of the pointer is on the picture.

const TOLERANCE: float = 0.0001


func test_the_pointer_is_full_size_in_a_window_as_wide_as_the_screen() -> void:
	assert_float(GameCursor.scale_for(1470.0, 1470.0)).is_equal_approx(1.0, TOLERANCE)


func test_the_pointer_shrinks_with_the_windows_width() -> void:
	assert_float(GameCursor.scale_for(1102.5, 1470.0)).is_equal_approx(0.75, TOLERANCE)


func test_the_pointer_is_never_under_its_smallest_size() -> void:
	assert_float(GameCursor.scale_for(100.0, 1470.0)).is_equal_approx(
		GameCursor.SMALLEST, TOLERANCE
	)


func test_the_pointer_is_never_over_its_full_size() -> void:
	assert_float(GameCursor.scale_for(3000.0, 1470.0)).is_equal_approx(1.0, TOLERANCE)


func test_a_screen_of_no_width_keeps_the_pointer_at_full_size() -> void:
	assert_float(GameCursor.scale_for(800.0, 0.0)).is_equal_approx(1.0, TOLERANCE)


func test_the_picture_is_resized_to_its_share() -> void:
	var full: Vector2i = GameCursor.PICTURE.get_image().get_size()

	assert_that(GameCursor.picture_at(0.5).get_size()).is_equal(full / 2)
	assert_that(GameCursor.picture_at(1.0).get_size()).is_equal(full)


func test_the_tip_of_the_pointer_is_on_the_picture() -> void:
	var image: Image = GameCursor.PICTURE.get_image()
	var tip: Vector2i = GameCursor.HOT_SPOT

	assert_float(image.get_pixelv(tip).a).is_greater(0.5)
