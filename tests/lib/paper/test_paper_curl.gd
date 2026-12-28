extends GdUnitTestSuite
## PaperCurl: a sheet peels at the corner asked for, from as far as asked for. FRONT-06.

const SIZE := Vector2(200.0, 100.0)
const REACH := Vector2(50.0, 40.0)
const TOLERANCE: float = 0.001


func test_only_its_corner_stands_up(
	corner: Corner,
	place: Vector2,
	_test_parameters := [
		[CORNER_BOTTOM_RIGHT, Vector2(1.0, 1.0)],
		[CORNER_BOTTOM_LEFT, Vector2(0.0, 1.0)],
		[CORNER_TOP_RIGHT, Vector2(1.0, 0.0)],
	]
) -> void:
	var curl: PaperCurl = PaperCurl.of_corner(SIZE, corner, REACH, 12.0)

	assert_float(_along(curl, place)).is_equal_approx(1.0, TOLERANCE)
	for other: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		if other != place:
			assert_float(_along(curl, other)).is_less(0.0)


func test_it_starts_as_far_from_the_corner_as_its_reach() -> void:
	var curl: PaperCurl = PaperCurl.of_corner(SIZE, CORNER_BOTTOM_RIGHT, REACH, 12.0)

	assert_float(_along(curl, Vector2(0.75, 1.0))).is_equal_approx(0.0, TOLERANCE)
	assert_float(_along(curl, Vector2(1.0, 0.6))).is_equal_approx(0.0, TOLERANCE)


## 0 where the sheet starts to rise, 1 at the corner, as the shaders work it out.
func _along(curl: PaperCurl, place: Vector2) -> float:
	return (curl.direction.dot(place) - curl.start) / (1.0 - curl.start)
