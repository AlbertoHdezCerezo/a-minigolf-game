extends GdUnitTestSuite
## UiThemeConfig: it picks the colours for a background, and gives each text role its size,
## font and time with the player's settings applied. A role it does not have is an error.
## ARC-20, ART-01, PLAT-11.

const JOST: Font = preload("res://assets/fonts/jost/jost.ttf")
const DARK_SKY: Color = Color("#2C293C")
const LIGHT_SKY: Color = Color("#BFE3DC")
const DIGITS: String = "0123456789"
const ONES: String = "1111111111"
const SIZE: int = 20

var _theme: UiThemeConfig
var _settings: UiSettings


func before_test() -> void:
	_settings = UiSettings.new()
	_theme = UiThemeConfig.new()
	_theme.scales = UiScalesConfig.new()
	_theme.scales.font = JOST
	_theme.title = _role(UiScalesConfig.TextSize.LG, UiColourSchemeConfig.Ink.MAIN)
	_theme.body = _role(UiScalesConfig.TextSize.SM, UiColourSchemeConfig.Ink.MAIN)
	_theme.numeric = _role(UiScalesConfig.TextSize.MD, UiColourSchemeConfig.Ink.MAIN)
	_theme.caption = _role(UiScalesConfig.TextSize.XS, UiColourSchemeConfig.Ink.QUIET)
	_theme.on_dark = UiColourSchemeConfig.new()
	_theme.on_light = UiColourSchemeConfig.new()
	_theme.on_light.ink = Color.BLACK


func test_a_dark_background_gets_the_colours_for_dark() -> void:
	assert_object(_theme.scheme_for(DARK_SKY)).is_same(_theme.on_dark)


func test_a_light_background_gets_the_colours_for_light() -> void:
	assert_object(_theme.scheme_for(LIGHT_SKY)).is_same(_theme.on_light)


func test_a_text_role_has_the_size_of_its_step() -> void:
	assert_int(_theme.text_size_of(UiThemeConfig.TITLE, _settings)).is_equal(_theme.scales.text_lg)
	assert_int(_theme.text_size_of(UiThemeConfig.CAPTION, _settings)).is_equal(
		_theme.scales.text_xs
	)


func test_the_players_text_scale_makes_every_role_larger() -> void:
	_theme.scales.text_sm = 10
	_settings.text_scale = 1.5

	assert_int(_theme.text_size_of(UiThemeConfig.BODY, _settings)).is_equal(15)


func test_a_text_role_that_does_not_exist_is_an_error() -> void:
	await (
		assert_error(func() -> void: _theme.text_role(&"Shout"))
		. is_push_error("Ui Theme has no text role 'Shout'.")
	)


func test_a_role_the_theme_was_left_without_is_an_error() -> void:
	_theme.title = null

	await (
		assert_error(func() -> void: _theme.text_role(UiThemeConfig.TITLE))
		. is_push_error("Ui Theme has no text role 'Title'.")
	)


func test_a_role_is_written_at_its_weight() -> void:
	_theme.title.weight = 700

	var font: FontVariation = _theme.font_of(UiThemeConfig.TITLE)

	assert_object(font.base_font).is_same(JOST)
	assert_array(font.variation_opentype.values()).is_equal([700])


func test_a_role_with_even_digits_writes_every_digit_as_wide() -> void:
	_theme.numeric.has_even_digits = true

	var font: Font = _theme.font_of(UiThemeConfig.NUMERIC)

	assert_float(_width(font, ONES)).is_equal(_width(font, DIGITS))


func test_a_role_without_them_writes_a_one_narrower() -> void:
	var font: Font = _theme.font_of(UiThemeConfig.BODY)

	assert_float(_width(font, ONES)).is_less(_width(font, DIGITS))


func test_a_role_with_tracking_takes_more_room() -> void:
	var plain: float = _width(_theme.font_of(UiThemeConfig.BODY), DIGITS)
	_theme.body.tracking = 2

	assert_float(_width(_theme.font_of(UiThemeConfig.BODY), DIGITS)).is_greater(plain)


func test_a_duration_is_the_one_of_its_step() -> void:
	assert_float(_theme.duration_of(UiScalesConfig.Duration.NORMAL, _settings)).is_equal(
		_theme.scales.duration_normal
	)


func test_with_less_motion_nothing_takes_time() -> void:
	_settings.reduces_motion = true

	assert_float(_theme.duration_of(UiScalesConfig.Duration.SLOW, _settings)).is_equal(0.0)


func _role(size: UiScalesConfig.TextSize, ink: UiColourSchemeConfig.Ink) -> UiTextRoleConfig:
	var role := UiTextRoleConfig.new()
	role.size = size
	role.ink = ink
	return role


func _width(font: Font, text: String) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE).x
