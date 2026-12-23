extends GdUnitTestSuite
## LevelEditorIcons: every icon it names can be drawn, and each is made once.


func test_every_icon_is_a_drawing_that_can_be_read() -> void:
	for icon: StringName in LevelEditorIcons.SHAPES:
		var image := Image.new()

		var error: Error = image.load_svg_from_string(LevelEditorIcons.source(icon))

		assert_int(error).override_failure_message("%s is not a drawing" % icon).is_equal(OK)
		assert_bool(image.is_invisible()).override_failure_message("%s is empty" % icon).is_false()


func test_an_icon_is_made_once_and_is_as_large_as_its_grid() -> void:
	var save: Texture2D = LevelEditorIcons.texture(LevelEditorIcons.SAVE)

	assert_object(LevelEditorIcons.texture(LevelEditorIcons.SAVE)).is_same(save)
	assert_vector(save.get_size()).is_equal(Vector2.ONE * LevelEditorIcons.GRID_SIZE)


func test_a_name_that_is_no_icon_gives_none() -> void:
	assert_bool(LevelEditorIcons.has(&"no_such_icon")).is_false()
	assert_object(LevelEditorIcons.texture(&"no_such_icon")).is_null()
	assert_bool(LevelEditorIcons.has(LevelEditorIcons.PENCIL)).is_true()


func test_a_dot_is_a_circle_of_the_size_asked() -> void:
	var dot: Texture2D = LevelEditorIcons.dot(12.0, Color.WHITE)

	assert_vector(dot.get_size()).is_equal(Vector2(12.0, 12.0))
	assert_object(LevelEditorIcons.dot(12.0, Color.WHITE)).is_same(dot)
	assert_object(LevelEditorIcons.dot(12.0, Color.BLACK)).is_not_same(dot)
