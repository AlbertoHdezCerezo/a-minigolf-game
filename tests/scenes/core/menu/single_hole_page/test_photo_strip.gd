extends GdUnitTestSuite
## PhotoStrip: it slides down round the roll its paper is bent over, until all of it is out of
## sight. FRONT-04, FRONT-06.

## How far the foot of the screen is below the middle of the strip.
const ABOVE: float = 374.0
const HALF_LENGTH: float = 750.0
const RADIUS: float = 1412.0
const NEAR: float = 0.001


func test_in_its_place_it_lies_as_it_was_laid() -> void:
	assert_bool(PhotoStrip.rolled_down(0.0, ABOVE).is_equal_approx(Transform3D())).is_true()


func test_out_of_sight_its_upper_end_is_under_the_foot_of_the_screen(
	above: float, _test_parameters := [[ABOVE], [600.0]]
) -> void:
	var turn: float = HALF_LENGTH / RADIUS
	var upper_end := Vector3(0.0, sin(turn) * RADIUS, (cos(turn) - 1.0) * RADIUS)

	assert_float((PhotoStrip.rolled_down(1.0, above) * upper_end).y).is_less(-above)


func test_on_its_way_it_never_leaves_its_roll() -> void:
	var middle_of_the_roll := Vector3(0.0, 0.0, -RADIUS)

	var there: Vector3 = PhotoStrip.rolled_down(0.5, ABOVE) * middle_of_the_roll

	assert_vector(there).is_equal_approx(middle_of_the_roll, Vector3.ONE * NEAR)
