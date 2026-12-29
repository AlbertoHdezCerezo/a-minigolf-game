extends GdUnitTestSuite
## PaperSheet: a picture on it fills it with its middle, and one that is made later is plain paper
## until then. FRONT-06, FRONT-07.

var _sheet: PaperSheet


func before_test() -> void:
	_sheet = auto_free(PaperSheet.new())
	_sheet.size = Vector2(50.0, 50.0)
	add_child(_sheet)


func test_it_shows_the_middle_of_a_picture_of_another_shape() -> void:
	_sheet.picture = ImageTexture.create_from_image(_tall_image())
	_sheet.refresh()

	assert_bool(_shown(&"has_picture")).is_true()
	assert_vector(_shown(&"picture_part")).is_equal_approx(
		Vector4(0.0, 0.25, 1.0, 0.5), Vector4.ONE * 0.001
	)


func test_it_is_plain_until_its_picture_is_made() -> void:
	var picture := ImageTexture.new()
	_sheet.picture = picture
	_sheet.refresh()
	assert_bool(_shown(&"has_picture")).is_false()

	picture.set_image(_tall_image())

	assert_bool(_shown(&"has_picture")).is_true()


func _tall_image() -> Image:
	return Image.create_empty(20, 40, false, Image.FORMAT_RGBA8)


## What its material is told.
func _shown(parameter: StringName) -> Variant:
	return (_sheet.material_override as ShaderMaterial).get_shader_parameter(parameter)
