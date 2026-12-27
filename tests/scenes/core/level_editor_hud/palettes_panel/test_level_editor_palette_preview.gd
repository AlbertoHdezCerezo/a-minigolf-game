extends GdUnitTestSuite
## LevelEditorPalettePreview: it shows a small hole of its own under the biome it is given,
## and has the game show its biome again afterwards. What it draws is checked by eye.
## EDIT-13, ARC-21.

var _preview: LevelEditorPalettePreview


func before_test() -> void:
	_preview = auto_free(LevelEditorPalettePreview.new())
	add_child(_preview)


func _biome(sky_top: Color) -> BiomeConfig:
	var biome := BiomeConfig.new()
	for section: StringName in BiomeFormat.SECTIONS:
		biome.set(section, BiomeFormat.new_part(section))
	biome.sky.top_color = sky_top
	return biome


func _sky_top() -> Color:
	var sky: ShaderMaterial = BiomeSky.ENVIRONMENT.sky.sky_material
	return sky.get_shader_parameter(&"top_color")


func test_it_shows_a_hole_with_a_tee_and_a_cup() -> void:
	var courses: Array[Node] = _preview.find_children("*", "Course", true, false)

	assert_int(courses.size()).is_equal(1)
	var course: Course = courses[0]
	assert_object(course.tee).is_not_null()
	assert_object(course.cup).is_not_null()


func test_a_picture_is_drawn_under_the_biome_it_is_given() -> void:
	_preview.draw_under(_biome(Color("#102030")))

	assert_that(_sky_top()).is_equal(Color("#102030"))


func test_the_biome_put_back_is_shown_again() -> void:
	_preview.draw_under(_biome(Color("#102030")))

	_preview.put_back(_biome(Color("#405060")))

	assert_that(_sky_top()).is_equal(Color("#405060"))


func test_it_listens_to_no_biome_once_one_is_put_back() -> void:
	var drawn: BiomeConfig = _biome(Color("#102030"))
	var back: BiomeConfig = _biome(Color("#405060"))
	_preview.draw_under(drawn)

	_preview.put_back(back)

	assert_bool(drawn.changed.has_connections()).is_false()
	assert_bool(back.changed.has_connections()).is_false()
