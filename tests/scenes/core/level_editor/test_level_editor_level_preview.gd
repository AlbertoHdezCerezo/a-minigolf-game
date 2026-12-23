extends GdUnitTestSuite
## LevelEditorLevelPreview: the card of a level shows the sky of its biome, and the picture
## of the level in its place once it is made.

const PICTURE_SIZE: Vector2 = Vector2(262.0, 150.0)

var _preview: LevelEditorLevelPreview


func before_test() -> void:
	_preview = auto_free(LevelEditorLevelPreview.new())
	_preview.size = PICTURE_SIZE
	add_child(_preview)


func test_it_paints_the_sky_of_the_biome() -> void:
	var biome: BiomeConfig = BiomeLibrary.new().read(BiomeLibrary.DEFAULT).biome

	_preview.show_sky(biome)
	await get_tree().process_frame

	var sky: ShaderMaterial = _preview.material
	assert_that(sky.get_shader_parameter(&"center_color")).is_equal(biome.sky.center_color)
	assert_that(sky.get_shader_parameter(&"size")).is_equal(PICTURE_SIZE)


func test_the_picture_of_the_level_takes_the_place_of_the_sky() -> void:
	var box: ShaderMaterial = _preview.material
	assert_float(box.get_shader_parameter(&"picture_share")).is_equal(0.0)
	var drawn := ImageTexture.create_from_image(Image.create_empty(8, 4, false, Image.FORMAT_RGBA8))

	_preview.picture = drawn
	await get_tree().process_frame

	assert_float(box.get_shader_parameter(&"picture_share")).is_equal(1.0)

	_preview.picture = null

	assert_float(box.get_shader_parameter(&"picture_share")).is_equal(0.0)
