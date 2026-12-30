extends GdUnitTestSuite
## HoleData, its flexible ramps: they stay on the tiles they join when the layers or the whole
## hole move, go with a layer that is removed, and count in what a hole says. TILE-14.

var _hole: HoleData


func before_test() -> void:
	_hole = HoleData.new()
	_hole.add_layer(1)
	_hole.add_layer(2)
	var low := HoleRampEnd.new(0, Rect2i(0, 0, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(2, Rect2i(3, 0, 1, 1), GridSide.WEST)
	_hole.ramps.append(HoleRamp.new(low, high))


func test_a_ramp_stays_on_its_layers_when_they_change_places(
	change: Callable,
	low: int,
	high: int,
	_test_parameters := [
		[func(hole: HoleData) -> void: hole.add_layer(0), 1, 3],
		[func(hole: HoleData) -> void: hole.add_layer(1), 0, 3],
		[func(hole: HoleData) -> void: hole.add_layer(3), 0, 2],
		[func(hole: HoleData) -> void: hole.remove_layer(1), 0, 1],
		[func(hole: HoleData) -> void: hole.move_layer(0, 2), 2, 1],
		[func(hole: HoleData) -> void: hole.move_layer(2, 0), 1, 0],
	]
) -> void:
	change.call(_hole)

	assert_int(_hole.ramps[0].from.layer).is_equal(low)
	assert_int(_hole.ramps[0].to.layer).is_equal(high)


func test_a_ramp_goes_with_either_layer_it_joins(
	layer: int, _test_parameters := [[0], [2]]
) -> void:
	_hole.remove_layer(layer)

	assert_array(_hole.ramps).is_empty()


func test_a_moved_hole_takes_its_ramps() -> void:
	_hole.move(Vector2i(1, -2))

	var low := HoleRampEnd.new(0, Rect2i(1, -2, 1, 1), GridSide.EAST)
	var high := HoleRampEnd.new(2, Rect2i(4, -2, 1, 1), GridSide.WEST)
	assert_bool(_hole.ramps[0].equals(HoleRamp.new(low, high))).is_true()


func test_a_copy_has_the_same_ramps_and_loses_them_on_its_own() -> void:
	var copy: HoleData = _hole.copy()
	assert_bool(copy.equals(_hole)).is_true()

	copy.ramps.clear()

	assert_int(_hole.ramps.size()).is_equal(1)
	assert_bool(copy.equals(_hole)).is_false()
	assert_str(copy.fingerprint()).is_not_equal(_hole.fingerprint())


func test_a_hole_with_another_ramp_is_another_hole() -> void:
	var other: HoleData = _hole.copy()
	other.ramps[0] = HoleRamp.new(other.ramps[0].from, other.ramps[0].to, 0.1)

	assert_bool(other.equals(_hole)).is_false()
