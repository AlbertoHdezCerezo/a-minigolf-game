extends GdUnitTestSuite
## LevelEditorButton: a pill as wide as its words, round when it has none, and its colours
## by its look and by whether it is on.

const INK: Color = Color.RED
const SURFACE: Color = Color.BLUE

var _button: LevelEditorButton


func before_test() -> void:
	_button = auto_free(LevelEditorButton.new())
	_button.theme = LevelEditorLook.theme(INK, SURFACE)
	add_child(_button)


func test_a_button_without_words_is_round() -> void:
	_button.height = 32.0

	assert_bool(_button.is_round()).is_true()
	assert_vector(_button.get_combined_minimum_size()).is_equal(Vector2(32.0, 32.0))


func test_a_pill_is_as_high_as_asked_and_wider_with_an_icon_and_a_key_hint() -> void:
	_button.text = "Erase"
	var plain: float = _button.get_combined_minimum_size().x
	assert_bool(_button.is_round()).is_false()
	assert_float(_button.get_combined_minimum_size().y).is_equal(28.0)

	_button.key_hint = "Shift"
	var with_hint: float = _button.get_combined_minimum_size().x
	_button.icon = LevelEditorIcons.texture(LevelEditorIcons.ERASE)
	var with_icon: float = _button.get_combined_minimum_size().x

	assert_float(with_hint).is_greater(plain)
	assert_float(with_icon).is_greater(with_hint)


func test_an_outlined_button_has_nothing_behind_it_and_its_content_in_the_ink() -> void:
	assert_float(_button.get_fill().a).is_equal(0.0)
	assert_bool(_button.get_content_color().is_equal_approx(INK)).is_true()


func test_a_button_that_is_on_is_filled_with_the_ink_and_shows_the_surface_colour() -> void:
	_button.toggle_mode = true

	_button.button_pressed = true

	assert_bool(_button.is_on()).is_true()
	assert_bool(_button.get_fill().is_equal_approx(INK)).is_true()
	assert_bool(_button.get_content_color().is_equal_approx(SURFACE)).is_true()


func test_a_button_with_its_own_on_colour_is_filled_with_it() -> void:
	_button.toggle_mode = true
	_button.on_color = LevelEditorLook.REMOVE

	_button.button_pressed = true

	assert_bool(_button.get_fill().is_equal_approx(LevelEditorLook.REMOVE)).is_true()
	assert_bool(_button.get_content_color().is_equal_approx(Color.WHITE)).is_true()


func test_the_surface_look_is_filled_with_the_surface_and_the_ink_look_with_the_ink() -> void:
	_button.look = LevelEditorButton.Look.SURFACE
	assert_bool(_button.get_fill().is_equal_approx(SURFACE)).is_true()
	assert_bool(_button.get_content_color().is_equal_approx(INK)).is_true()

	_button.look = LevelEditorButton.Look.INK
	assert_bool(_button.get_fill().is_equal_approx(INK)).is_true()
	assert_bool(_button.get_content_color().is_equal_approx(SURFACE)).is_true()


func test_a_rounded_outline_stays_inside_its_box_and_touches_its_sides() -> void:
	var box := Rect2(10.0, 20.0, 80.0, 28.0)

	var outline: PackedVector2Array = LevelEditorButton.rounded_outline(box, 14.0)

	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		bounds = bounds.expand(point)
	assert_bool(bounds.position.is_equal_approx(box.position)).is_true()
	assert_bool(bounds.end.is_equal_approx(box.end)).is_true()


func test_a_pill_with_more_room_at_its_ends_is_wider_by_that_room() -> void:
	var roomy: LevelEditorButton = auto_free(LevelEditorButton.new())
	_button.text = "Cancel"
	roomy.text = "Cancel"
	roomy.theme = _button.theme
	add_child(roomy)

	roomy.side = LevelEditorButton.SIDE + 4.0

	assert_float(roomy.get_minimum_size().x).is_equal(_button.get_minimum_size().x + 8.0)
	assert_float(roomy.get_minimum_size().y).is_equal(_button.get_minimum_size().y)
