extends GdUnitTestSuite
## RaysSkyShapeConfig: a sky in rays, which gives the shader how wide they fan out.


func test_it_is_rays_and_gives_its_spread_as_the_curve() -> void:
	var rays := RaysSkyShapeConfig.new()
	rays.spread = 0.8

	assert_int(rays.get_kind()).is_equal(SkyShapeConfig.Kind.RAYS)
	assert_float(rays.get_curve()).is_equal_approx(0.8, 0.0001)


func test_rays_run_side_by_side_until_they_are_spread() -> void:
	assert_float(RaysSkyShapeConfig.new().get_curve()).is_equal(0.0)
