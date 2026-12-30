extends GdUnitTestSuite
## HoleRamp: two ends and how the ramp is tuned: within what a ramp can have, in the steps a
## file keeps, and the same when it is moved with its tiles. TILE-14.

var _low := HoleRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST)
var _high := HoleRampEnd.new(4, Rect2i(6, 2, 1, 3), GridSide.WEST)


func test_a_ramp_is_tuned_in_the_steps_a_file_keeps() -> void:
	var ramp := HoleRamp.new(_low, _high, 0.333, 0.666, 1.6)

	assert_float(ramp.curve).is_equal_approx(0.33, 0.00001)
	assert_float(ramp.slope).is_equal_approx(0.67, 0.00001)
	assert_float(ramp.width).is_equal(1.5)


func test_a_ramp_is_tuned_within_its_limits_and_is_as_wide_as_its_longer_side_at_most() -> void:
	var most := HoleRamp.new(_low, _high, 4.0, 4.0, 9.0)
	var least := HoleRamp.new(_low, _high, -1.0, -1.0, 0.0)

	assert_array([most.curve, most.slope, most.width]).is_equal([HoleRamp.MAX_CURVE, 1.0, 3.0])
	assert_array([least.curve, least.slope, least.width]).is_equal([0.0, 0.0, HoleRamp.MIN_WIDTH])


func test_a_moved_ramp_joins_the_moved_tiles_and_is_tuned_the_same() -> void:
	var ramp := HoleRamp.new(_low, _high, 0.2, 0.7, 2.0)

	var moved: HoleRamp = ramp.moved(1, 5, Vector2i(-2, 3))

	var low := HoleRampEnd.new(1, Rect2i(0, 3, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(5, Rect2i(4, 5, 1, 3), GridSide.WEST)
	assert_bool(moved.equals(HoleRamp.new(low, high, 0.2, 0.7, 2.0))).is_true()


func test_a_ramp_joined_or_tuned_another_way_is_another_ramp() -> void:
	var ramp := HoleRamp.new(_low, _high)

	assert_bool(ramp.equals(HoleRamp.new(_low, _high))).is_true()
	assert_bool(ramp.equals(HoleRamp.new(_high, _low))).is_false()
	assert_bool(ramp.equals(HoleRamp.new(_low, _high, 0.4))).is_false()
	assert_bool(ramp.equals(HoleRamp.new(_low, _high, 0.5, 0.1))).is_false()
	assert_bool(ramp.equals(HoleRamp.new(_low, _high, 0.5, 0.0, 2.0))).is_false()
	assert_bool(ramp.equals(null)).is_false()
