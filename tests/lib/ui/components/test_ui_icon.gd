extends GdUnitTestSuite
## UiIcon: a line drawing is drawn again for the size it is shown at, and any other
## texture is shown as it is. ARC-21.

const DRAWING: Texture2D = preload("res://lib/ui/components/icons/search.svg")
const SIDE: int = 14

var _icon: UiIcon


func before_test() -> void:
	_icon = auto_free(UiIcon.new())
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_icon)
	_icon.size = Vector2(SIDE, SIDE)


func test_a_line_drawing_is_drawn_for_its_size() -> void:
	_icon.picture = DRAWING

	assert_object(_icon.texture).is_not_same(DRAWING)
	assert_object(_icon.texture.get_size()).is_equal(Vector2(SIDE, SIDE))


func test_resized_it_is_drawn_again() -> void:
	_icon.picture = DRAWING

	_icon.size = Vector2(SIDE * 2, SIDE * 2)

	assert_object(_icon.texture.get_size()).is_equal(Vector2(SIDE * 2, SIDE * 2))


func test_another_texture_is_shown_as_it_is() -> void:
	var plain: Texture2D = GradientTexture2D.new()

	_icon.picture = plain

	assert_object(_icon.texture).is_same(plain)


func test_without_a_picture_it_shows_nothing() -> void:
	_icon.picture = DRAWING

	_icon.picture = null

	assert_object(_icon.texture).is_null()
