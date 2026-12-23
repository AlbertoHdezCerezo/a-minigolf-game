extends GdUnitTestSuite
## LevelEditorTilePill: a pill with its own room at the sides and between its parts, and
## words of a size between two whole ones.

var _pill: LevelEditorTilePill


func before_test() -> void:
	_pill = auto_free(LevelEditorTilePill.new())
	add_child(_pill)


func test_a_pill_is_as_wide_as_its_parts_with_their_room() -> void:
	_pill.text = "Draw"
	_pill.height = 26.0
	_pill.padding_left = 7.0
	_pill.padding_right = 9.0
	_pill.gap = 5.0
	var words: float = _pill.width_of(_pill.get_theme_default_font(), "Draw")

	assert_vector(_pill.get_minimum_size()).is_equal(Vector2(ceilf(7.0 + words + 9.0), 26.0))

	_pill.icon = LevelEditorIcons.texture(LevelEditorIcons.PEN)
	_pill.icon_size = 12.0

	assert_float(_pill.get_minimum_size().x).is_equal(ceilf(7.0 + 12.0 + 5.0 + words + 9.0))


func test_a_key_hint_comes_after_the_words_or_alone_after_the_icon() -> void:
	_pill.icon = LevelEditorIcons.texture(LevelEditorIcons.ROTATE)
	_pill.icon_size = 12.0
	_pill.key_hint = "R"
	var hint: float = _pill.width_of(LevelEditorLook.medium_of(_pill), "R")

	assert_bool(_pill.is_round()).is_false()
	assert_float(_pill.get_minimum_size().x).is_equal(ceilf(9.0 + 12.0 + 5.0 + hint + 11.0))


func test_words_of_a_size_between_two_whole_ones_are_between_them_in_width() -> void:
	var font: Font = _pill.get_theme_default_font()
	_pill.type_size = 11.0
	var smaller: float = _pill.width_of(font, "Obstacles")
	_pill.type_size = 12.0
	var larger: float = _pill.width_of(font, "Obstacles")

	_pill.type_size = 11.5

	assert_float(_pill.width_of(font, "Obstacles")).is_between(smaller, larger)


func test_a_pill_without_words_is_a_round_button() -> void:
	_pill.icon = LevelEditorIcons.texture(LevelEditorIcons.ROTATE)
	_pill.height = 26.0

	assert_vector(_pill.get_minimum_size()).is_equal(Vector2(26.0, 26.0))
