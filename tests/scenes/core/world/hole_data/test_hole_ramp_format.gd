extends GdUnitTestSuite
## HoleRampFormat: a ramp is written on one line and read back the same, what is left out is as
## in a new ramp, and a broken one is refused with a reason. TILE-14.

const RAMP: String = (
	'{ "from": { "layer": 0, "rect": [1, 0, 1, 1], "side": "east" },'
	+ ' "to": { "layer": 2, "rect": [3, -1, 3, -1], "side": "south" },'
	+ ' "curve": 0.35, "slope": 1.0, "width": 1.5 }'
)
const LOW: String = '{ "layer": 0, "rect": [0, 0, 0, 0], "side": "east" }'
const HIGH: String = '{ "layer": 1, "rect": [2, 0, 2, 0], "side": "west" }'

var _format := HoleRampFormat.new()


func test_a_ramp_is_written_on_one_line_and_read_back_the_same() -> void:
	var low := HoleRampEnd.new(0, Rect2i(1, 0, 1, 2), GridSide.EAST)
	var high := HoleRampEnd.new(2, Rect2i(3, -1, 1, 1), GridSide.SOUTH)
	var ramp := HoleRamp.new(low, high, 0.35, 1.0, 1.5)

	var read: HoleRamp = _format.parse(RAMP).value

	assert_str(_format.to_text(ramp)).is_equal(RAMP)
	assert_bool(read.equals(ramp)).is_true()


func test_the_tuning_left_out_is_that_of_a_new_ramp() -> void:
	var read: HoleRamp = _format.parse('{ "from": %s, "to": %s }' % [LOW, HIGH]).value

	assert_bool(read.equals(HoleRamp.new(read.from, read.to))).is_true()


func test_the_corners_of_a_rect_are_read_either_way_round() -> void:
	var read: HoleRamp = _format.parse(RAMP.replace("[1, 0, 1, 1]", "[1, 1, 1, 0]")).value

	assert_that(read.from.cells).is_equal(Rect2i(1, 0, 1, 2))


func test_a_broken_ramp_is_refused_with_a_reason(
	broken: String,
	reason: String,
	_test_parameters := [
		["{}", "from and to"],
		['{ "from": LOW }', "from and to"],
		['{ "from": LOW, "to": HIGH, "colour": 1 }', "holds only"],
		[
			'{ "from": LOW, "to": { "layer": -1, "rect": [0, 0, 0, 0], "side": "east" } }',
			"from and"
		],
		['{ "from": LOW, "to": { "layer": 1, "rect": [0, 0, 0], "side": "east" } }', "from and to"],
		[
			'{ "from": LOW, "to": { "layer": 1, "rect": [0, 0, 0, 0], "side": "up" } }',
			"from and to"
		],
		['{ "from": LOW, "to": { "layer": 1, "rect": [0, 0, 0, 0], "side": 2 } }', "from and to"],
		[
			'{ "from": LOW, "to": { "layer": 1, "rect": [0, 0, 16, 0], "side": "east" } }',
			"from and"
		],
		[
			'{ "from": LOW, "to": { "layer": 1, "rect": [2.5, 0, 2.5, 0], "side": "east" } }',
			"whole"
		],
		['{ "from": LOW, "to": LOW }', "two different layers"],
		['{ "from": LOW, "to": { "layer": 1, "rect": [65, 0, 65, 0], "side": "east" } }', "apart"],
		['{ "from": LOW, "to": HIGH, "curve": 0.95 }', "curve"],
		['{ "from": LOW, "to": HIGH, "slope": "steep" }', "slope"],
		['{ "from": LOW, "to": HIGH, "width": 1.25 }', "width"],
	]
) -> void:
	# LOW and HIGH stand for good ends.
	var parsed: Parsed = _format.parse(broken.replace("LOW", LOW).replace("HIGH", HIGH))

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains(reason)
