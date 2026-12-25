extends GdUnitTestSuite
## UiKeyHint: a key cap that shows a key, or quiet words when it is not boxed. With no key, or
## on a device with no keyboard, it is hidden. ARC-21, PLAT-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const KEY_HINT: PackedScene = preload("res://lib/ui/components/ui_key_hint.tscn")

var _stage: UiStage
var _hint: UiKeyHint


func before_test() -> void:
	_stage = UiStage.new(self)
	_hint = KEY_HINT.instantiate()
	_hint.key = "Esc"
	_stage.add(_hint, Vector2.ZERO, true)


func test_it_shows_its_key() -> void:
	assert_bool(_hint.visible).is_true()
	assert_str(_label().text).is_equal("Esc")


func test_with_no_key_it_is_hidden() -> void:
	_hint.key = ""

	assert_bool(_hint.visible).is_false()


func test_with_no_keyboard_it_is_hidden() -> void:
	_stage.root.settings.has_keyboard = false

	assert_bool(_hint.visible).is_false()


func test_the_keyboard_back_it_shows_again() -> void:
	_stage.root.settings.has_keyboard = false

	_stage.root.settings.has_keyboard = true

	assert_bool(_hint.visible).is_true()


func test_its_key_is_in_the_quiet_ink() -> void:
	assert_object(_ink()).is_equal(_stage.scheme.ink_quiet)


func test_on_a_fill_of_the_ink_its_key_is_in_the_inverse_ink() -> void:
	_hint.is_inverse = true

	assert_object(_ink()).is_equal(_stage.scheme.ink_inverse)


func test_lit_it_is_filled_with_the_ink_and_written_in_the_inverse_ink() -> void:
	_hint.is_lit = true

	assert_object(_stage.background_of(_hint)).is_equal(_stage.scheme.ink)
	assert_object(_ink()).is_equal(_stage.scheme.ink_inverse)

	_hint.is_lit = false

	assert_float(_stage.background_of(_hint).a).is_equal(0.0)
	assert_object(_ink()).is_equal(_stage.scheme.ink_quiet)


func test_it_has_an_outline() -> void:
	assert_object(_stage.border_of(_hint)).is_equal(_stage.scheme.ink_faint)


func test_not_boxed_it_has_no_outline() -> void:
	_hint.is_boxed = false

	assert_float(_stage.border_of(_hint).a).is_equal(0.0)


func _label() -> Label:
	return _hint.get_node("%Key")


func _ink() -> Color:
	return _label().get_theme_color(UiThemeConfig.FONT_COLOR)
