extends GdUnitTestSuite
## BandsSkyShapeConfig: a sky in straight bands, with no setting of its own.


func test_it_is_bands_with_no_curve() -> void:
	var bands := BandsSkyShapeConfig.new()

	assert_int(bands.get_kind()).is_equal(SkyShapeConfig.Kind.BANDS)
	assert_float(bands.get_curve()).is_equal(0.0)
