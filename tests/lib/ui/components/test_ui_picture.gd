extends GdUnitTestSuite
## UiPicture: it shows its picture whole in the middle of its box, or fills its box with
## it, with the corners of a surface of the theme. ARC-21, ARC-20.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const AT: Vector2 = Vector2(100.0, 100.0)

var _stage: UiStage
var _picture: UiPicture


func before_test() -> void:
	_stage = UiStage.new(self)
	_picture = UiPicture.new()
	_picture.texture = _texture(40, 20)
	_stage.add(_picture, AT)
	_picture.size = Vector2(100.0, 100.0)
	await get_tree().process_frame


func _texture(width: int, height: int) -> ImageTexture:
	return ImageTexture.create_from_image(
		Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	)


func _popup_radius() -> float:
	return _picture.get_theme_constant(UiThemeConfig.CORNER_RADIUS, UiThemeConfig.POPUP)


func test_its_picture_shows_whole_in_the_middle_of_its_box() -> void:
	assert_that(_picture.get_shown_rect()).is_equal(Rect2(0.0, 25.0, 100.0, 50.0))


func test_filling_its_picture_takes_all_of_its_box() -> void:
	_picture.is_filling = true

	assert_that(_picture.get_shown_rect()).is_equal(Rect2(0.0, 0.0, 100.0, 100.0))


func test_its_corners_are_those_of_its_surface_in_the_theme() -> void:
	assert_float(_popup_radius()).is_greater(0.0)
	assert_float(_picture.get_corner_radius()).is_equal(_popup_radius())

	_picture.surface = UiThemeConfig.CARD

	var card: float = _picture.get_theme_constant(UiThemeConfig.CORNER_RADIUS, UiThemeConfig.CARD)
	assert_float(_picture.get_corner_radius()).is_equal(card)


func test_sitting_inside_its_surface_its_corners_are_tighter_by_as_much() -> void:
	_picture.inset = 1.0

	assert_float(_picture.get_corner_radius()).is_equal(_popup_radius() - 1.0)


func test_its_corners_are_never_more_than_half_of_what_shows() -> void:
	_picture.texture = _texture(100, 2)

	assert_float(_picture.get_corner_radius()).is_equal(1.0)


func test_without_a_picture_it_takes_its_box_and_draws_nothing() -> void:
	_picture.texture = null

	assert_that(_picture.get_shown_rect()).is_equal(Rect2(0.0, 0.0, 100.0, 100.0))
