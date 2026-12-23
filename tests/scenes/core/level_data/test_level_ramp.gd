extends GdUnitTestSuite
## LevelRamp: two ends and how the ramp is tuned; a copy is its own ramp, and tidy keeps
## curve, slope and width within what a ramp can have.


func test_a_new_ramp_bends_a_little_climbs_evenly_and_is_one_tile_wide() -> void:
	var ramp := LevelRamp.new()

	assert_float(ramp.curve).is_equal(0.5)
	assert_float(ramp.slope).is_equal(0.0)
	assert_float(ramp.width).is_equal(1.0)
	assert_object(ramp.from).is_not_null()
	assert_object(ramp.to).is_not_null()


func test_a_copy_is_the_same_ramp_with_ends_of_its_own() -> void:
	var ramp: LevelRamp = _ramp()
	ramp.curve = 0.2
	ramp.slope = 0.7
	ramp.width = 0.75

	var copy: LevelRamp = ramp.duplicate()

	assert_bool(copy.equals(ramp)).is_true()
	assert_object(copy.from).is_not_same(ramp.from)
	copy.to.cells.position.x += 1
	assert_bool(copy.equals(ramp)).is_false()
	assert_bool(ramp.equals(null)).is_false()


func test_a_ramp_tuned_another_way_is_another_ramp() -> void:
	var ramp: LevelRamp = _ramp()
	var wider: LevelRamp = ramp.duplicate()
	wider.width = 0.5

	assert_bool(wider.equals(ramp)).is_false()


func test_a_ramp_is_at_most_as_wide_as_its_longer_side() -> void:
	var ramp: LevelRamp = _ramp()
	assert_float(ramp.widest()).is_equal(1.0)

	ramp.to.cells = Rect2i(6, 2, 1, 3)

	assert_float(ramp.widest()).is_equal(3.0)


func test_tidy_keeps_curve_slope_and_width_within_their_limits() -> void:
	var ramp: LevelRamp = _ramp()
	ramp.curve = 4.0
	ramp.slope = -1.0
	ramp.width = 2.6
	ramp.tidy()
	assert_float(ramp.curve).is_equal(LevelRamp.MAX_CURVE)
	assert_float(ramp.slope).is_equal(0.0)
	assert_float(ramp.width).is_equal(1.0)

	ramp.width = 0.1
	ramp.tidy()
	assert_float(ramp.width).is_equal(LevelRamp.MIN_WIDTH)

	# Curve and slope to the hundredth, as a level file keeps them.
	ramp.curve = 0.333
	ramp.slope = 0.666
	ramp.tidy()
	assert_float(ramp.curve).is_equal_approx(0.33, 0.00001)
	assert_float(ramp.slope).is_equal_approx(0.67, 0.00001)


func test_a_ramp_fits_a_level_that_has_its_layers_and_is_not_too_long() -> void:
	var ramp: LevelRamp = _ramp()
	assert_bool(ramp.fits(5)).is_true()
	# Its higher end is on layer 4.
	assert_bool(ramp.fits(4)).is_false()

	ramp.to.cells.position.x += LevelRamp.MAX_REACH
	assert_bool(ramp.fits(5)).is_false()

	ramp = _ramp()
	ramp.from.cells.size = Vector2i(1, LevelRamp.MAX_SIDE + 1)
	assert_bool(ramp.fits(5)).is_false()
	ramp.from.cells.size = Vector2i(0, 1)
	assert_bool(ramp.fits(5)).is_false()

	ramp = _ramp()
	ramp.from.side = GridSide.EAST | GridSide.NORTH
	assert_bool(ramp.fits(5)).is_false()
	ramp.from.side = GridSide.EAST
	ramp.from.layer = -1
	assert_bool(ramp.fits(5)).is_false()

	# A width is a whole number of quarter tiles.
	ramp.width = 0.8
	ramp.tidy()
	assert_float(ramp.width).is_equal(0.75)


func _ramp() -> LevelRamp:
	return LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(2, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(4, Rect2i(6, 2, 1, 1), GridSide.WEST)
	)
