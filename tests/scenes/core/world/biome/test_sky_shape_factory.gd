extends GdUnitTestSuite
## SkyShapeFactory: it makes the shape of the kind asked for, by kind or by the word a file
## names it with, and turns a shape into another kind without losing what both have.


func test_each_kind_is_made_as_its_own_class() -> void:
	var bands: SkyShapeConfig = SkyShapeFactory.of_kind(SkyShapeConfig.Kind.BANDS)
	var arcs: SkyShapeConfig = SkyShapeFactory.of_kind(SkyShapeConfig.Kind.ARCS)
	var rays: SkyShapeConfig = SkyShapeFactory.of_kind(SkyShapeConfig.Kind.RAYS)

	assert_object(bands).is_instanceof(BandsSkyShapeConfig)
	assert_object(arcs).is_instanceof(ArcsSkyShapeConfig)
	assert_object(rays).is_instanceof(RaysSkyShapeConfig)


func test_every_kind_has_a_word_that_makes_it() -> void:
	assert_int(SkyShapeFactory.KINDS.size()).is_equal(SkyShapeConfig.Kind.size())
	for word: String in SkyShapeFactory.KINDS:
		var shape: SkyShapeConfig = SkyShapeFactory.named(word)

		assert_int(shape.get_kind()).is_equal(SkyShapeFactory.KINDS[word])
		assert_str(SkyShapeFactory.word_of(shape)).is_equal(word)


func test_a_word_that_names_no_kind_makes_nothing() -> void:
	assert_object(SkyShapeFactory.named("swirls")).is_null()


func test_a_shape_turned_into_another_kind_keeps_what_both_have() -> void:
	var arcs := ArcsSkyShapeConfig.new()
	arcs.resource_name = "Mine"
	arcs.curve = 2.0
	arcs.repeats = 3.0
	arcs.disc_radius = 0.2

	var rays := SkyShapeFactory.as_kind(arcs, SkyShapeConfig.Kind.RAYS) as RaysSkyShapeConfig

	assert_str(rays.resource_name).is_equal("Mine")
	assert_float(rays.repeats).is_equal(3.0)
	assert_float(rays.disc_radius).is_equal_approx(0.2, 0.0001)
	assert_float(rays.spread).is_equal(0.0)
	assert_float(arcs.curve).is_equal(2.0)
