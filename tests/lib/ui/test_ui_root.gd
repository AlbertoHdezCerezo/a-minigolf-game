extends GdUnitTestSuite
## UiRoot: it builds the theme everything under it is drawn with, and builds it again when
## the player's settings, the UI theme or what it is over change. ARC-20, PLAT-11.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")

var _root: UiRoot
var _label: Label


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	_label = Label.new()
	_root.add_child(_label)
	add_child(_root)


func test_a_label_under_it_is_written_as_the_theme_says() -> void:
	assert_int(_size()).is_equal(_root.ui_theme.scales.text_sm)
	assert_object(_ink()).is_equal(_root.ui_theme.on_dark.ink)


func test_a_larger_text_scale_reaches_the_label() -> void:
	_root.settings.text_scale = 1.4

	assert_int(_size()).is_equal(roundi(_root.ui_theme.scales.text_sm * 1.4))


func test_a_change_of_the_theme_reaches_the_label() -> void:
	_root.ui_theme.scales.set_value(&"text_sm", 30)

	assert_int(_size()).is_equal(30)


func test_over_a_light_background_the_label_takes_the_inks_for_light() -> void:
	_root.background = Color.WHITE

	assert_object(_ink()).is_equal(_root.ui_theme.on_light.ink)


func test_another_dark_background_keeps_the_theme_it_built() -> void:
	var built: Theme = _root.theme

	_root.background = Color(0.1, 0.1, 0.2)

	assert_object(_root.theme).is_same(built)


func test_other_settings_take_the_place_of_the_first() -> void:
	var larger := UiSettings.new()
	larger.text_scale = 1.6

	_root.settings = larger

	assert_int(_size()).is_equal(roundi(_root.ui_theme.scales.text_sm * 1.6))


func test_settings_it_let_go_of_change_nothing() -> void:
	var first: UiSettings = _root.settings
	_root.settings = UiSettings.new()

	first.text_scale = 1.6

	assert_int(_size()).is_equal(_root.ui_theme.scales.text_sm)


func _size() -> int:
	return _label.get_theme_font_size(UiThemeConfig.FONT_SIZE)


func _ink() -> Color:
	return _label.get_theme_color(UiThemeConfig.FONT_COLOR)


func test_the_theme_over_a_colour_has_the_inks_for_that_colour() -> void:
	var over_white: Theme = _root.theme_over(Color.WHITE)

	assert_object(over_white.get_color(UiThemeConfig.INK_MAIN, UiThemeConfig.INK)).is_equal(
		_root.ui_theme.on_light.ink
	)
	assert_object(_root.theme.get_color(UiThemeConfig.INK_MAIN, UiThemeConfig.INK)).is_equal(
		_root.ui_theme.on_dark.ink
	)
