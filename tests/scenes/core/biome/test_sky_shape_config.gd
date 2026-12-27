extends GdUnitTestSuite
## SkyShapeConfig: every kind of shape has the settings of the blend and of the disc, and
## starts as the plain fade up the screen with no disc.

const SHARED: Array[String] = [
	"center_height",
	"tilt_degrees",
	"repeats",
	"steps",
	"top_reach",
	"bottom_reach",
	"disc_x",
	"disc_y",
	"disc_radius",
	"disc_softness",
]


func test_every_kind_has_the_settings_of_the_blend_and_of_the_disc() -> void:
	for kind: SkyShapeConfig.Kind in SkyShapeFactory.KINDS.values():
		var names: Array[String] = []
		for setting: Dictionary in ConfigValues.settings_of(SkyShapeFactory.of_kind(kind)):
			names.append(str(setting["name"]))

		assert_array(names).contains(SHARED)


func test_a_new_shape_is_the_plain_fade_with_no_disc() -> void:
	var shape: SkyShapeConfig = BandsSkyShapeConfig.new()

	assert_float(shape.center_height).is_equal(0.5)
	assert_float(shape.repeats).is_equal(1.0)
	assert_float(shape.steps).is_equal(0.0)
	assert_float(shape.disc_radius).is_equal(0.0)
	assert_float(shape.get_curve()).is_equal(0.0)
