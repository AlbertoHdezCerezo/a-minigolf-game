extends GdUnitTestSuite
## ArcsSkyShapeConfig: a sky in arcs, which gives the shader how tight they are.


func test_it_is_arcs_and_gives_its_curve() -> void:
	var arcs := ArcsSkyShapeConfig.new()
	arcs.curve = -1.5

	assert_int(arcs.get_kind()).is_equal(SkyShapeConfig.Kind.ARCS)
	assert_float(arcs.get_curve()).is_equal(-1.5)
