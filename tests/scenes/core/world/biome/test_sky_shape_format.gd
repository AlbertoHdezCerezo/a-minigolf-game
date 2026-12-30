extends GdUnitTestSuite
## SkyShapeFormat: the shape of a sky is written as a JSON text a person can write by hand
## and read back, its kind chooses the settings it can have, and a text that is not a shape
## is refused with a reason. EDIT-13.

var _format: SkyShapeFormat = SkyShapeFormat.new()


func test_a_shape_reads_back_as_it_was_written() -> void:
	var rays := RaysSkyShapeConfig.new()
	rays.resource_name = "Rays from above"
	rays.spread = 0.8
	rays.repeats = 5.0

	var read: Parsed = _format.parse(_format.to_text(rays))

	assert_str(read.error).is_empty()
	var shape: RaysSkyShapeConfig = read.value
	assert_str(shape.resource_name).is_equal("Rays from above")
	assert_float(shape.spread).is_equal_approx(0.8, 0.0001)
	assert_float(shape.repeats).is_equal(5.0)


func test_the_text_names_the_kind_and_holds_every_setting_of_it() -> void:
	var arcs := ArcsSkyShapeConfig.new()

	var data: Dictionary = JSON.parse_string(_format.to_text(arcs))

	var values: Dictionary = data["shape"]
	assert_str(values["kind"]).is_equal("arcs")
	for setting: Dictionary in ConfigValues.settings_of(arcs):
		assert_bool(values.has(setting["name"])).is_true()


func test_a_shape_with_no_kind_is_bands_and_a_setting_left_out_keeps_its_default() -> void:
	var read: Parsed = _format.parse('{"version": 1, "shape": {"repeats": 3.0}}')

	assert_str(read.error).is_empty()
	assert_object(read.value).is_instanceof(BandsSkyShapeConfig)
	var shape: SkyShapeConfig = read.value
	assert_float(shape.repeats).is_equal(3.0)
	assert_float(shape.center_height).is_equal(0.5)


@warning_ignore("unused_parameter")
func test_a_text_that_is_not_a_shape_is_refused(
	text: String,
	reason: String,
	_test_parameters := [
		["{", "Not JSON"],
		["[]", "one JSON object"],
		["{}", "version"],
		['{"version": 2}', "version"],
		['{"version": 1, "name": 3}', "name"],
		['{"version": 1, "colours": {}}', 'no "colours"'],
		['{"version": 1, "shape": []}', "shape is an object"],
		['{"version": 1, "shape": {"kind": "swirls"}}', "kind is one of: bands, arcs, rays"],
		['{"version": 1, "shape": {"kind": 2}}', "kind is one of"],
		['{"version": 1, "shape": {"kind": "bands", "spread": 1.0}}', 'no setting "spread"'],
		['{"version": 1, "shape": {"kind": "rays", "spread": 9.0}}', "spread is between"],
		['{"version": 1, "shape": {"repeats": "many"}}', "repeats is a number"],
	]
) -> void:
	var read: Parsed = _format.parse(text)

	assert_object(read.value).is_null()
	assert_str(read.error).contains(reason)
