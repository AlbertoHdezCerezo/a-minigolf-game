extends GdUnitTestSuite
## PictureFit: a picture that fills a box of another shape shows its middle, and what does not fit
## is left out. FRONT-07.


func test_a_tall_picture_fills_a_square_with_its_middle() -> void:
	var part: Rect2 = PictureFit.filling_part(Vector2(100.0, 200.0), Vector2(30.0, 30.0))

	assert_bool(part.is_equal_approx(Rect2(0.0, 0.25, 1.0, 0.5))).is_true()


func test_a_wide_picture_fills_a_square_with_its_middle() -> void:
	var part: Rect2 = PictureFit.filling_part(Vector2(400.0, 100.0), Vector2(30.0, 30.0))

	assert_bool(part.is_equal_approx(Rect2(0.375, 0.0, 0.25, 1.0))).is_true()


func test_a_picture_of_the_shape_of_its_box_shows_whole() -> void:
	var part: Rect2 = PictureFit.filling_part(Vector2(40.0, 20.0), Vector2(100.0, 50.0))

	assert_that(part).is_equal(Rect2(0.0, 0.0, 1.0, 1.0))


func test_a_picture_with_no_size_shows_whole() -> void:
	var part: Rect2 = PictureFit.filling_part(Vector2.ZERO, Vector2(30.0, 30.0))

	assert_that(part).is_equal(Rect2(0.0, 0.0, 1.0, 1.0))
